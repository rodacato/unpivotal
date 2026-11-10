use crate::actions;
use crate::adopt;
use crate::board::{Board, Item, Panel, ShortId, Status};
use crate::derive::{self, OpenPr, Signal};
use crate::fetch;
use crate::github::GitHub;
use anyhow::{Context, Result, bail};
use clap::{Parser, Subcommand};
use std::io::{BufRead, IsTerminal, Write};

const LOW_FUEL: usize = 3;
const DONE_SHOWN: usize = 5;

#[derive(Parser)]
#[command(name = "unpivotal", about = "Pivotal Tracker's model on top of GitHub Projects")]
pub struct Cli {
    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// Every project: agent-ready items, work in flight, open PRs, drift
    Status,
    /// One project's panels: Icebox, Backlog, In flight, Done
    Board { project: String },
    /// One item, with its body and what its PR says
    Show { id: ShortId },
    /// Print an item as a prompt to paste into an agent session
    Copy { id: ShortId },
    /// Take an item: Started, assigned to you, so no other session takes it
    Claim { id: ShortId },
    /// Accept an item as done (a person only: needs a terminal and the ID typed again)
    Accept { id: ShortId },
    /// Send an item back to Started with the reason written on it
    Reject {
        id: ShortId,
        #[arg(long)]
        reason: String,
    },
    /// Bring a board onto unpivotal's statuses, Short ID field and settings
    Adopt {
        board: String,
        #[arg(long)]
        dry_run: bool,
        #[arg(long)]
        prefix: Option<String>,
    },
}

pub async fn run(cli: Cli) -> Result<()> {
    let github = GitHub;
    match cli.command {
        Command::Status => status(github).await,
        Command::Board { project } => board(github, &project).await,
        Command::Show { id } => show(github, &id).await,
        Command::Copy { id } => copy(github, &id).await,
        Command::Claim { id } => claim(github, &id).await,
        Command::Accept { id } => accept(github, &id).await,
        Command::Reject { id, reason } => reject(github, &id, &reason).await,
        Command::Adopt { board, dry_run, prefix } => adopt_board(github, &board, dry_run, prefix).await,
    }
}

async fn status(github: GitHub) -> Result<()> {
    let (boards, prs) = tokio::try_join!(fetch::all_boards(github), fetch::open_pull_requests(github))?;
    println!("{:<16} {:>6} {:>10} {:>9} {:>6}  ", "project", "ready", "in flight", "open PRs", "drift");
    for board in &boards {
        let drift = board
            .items
            .iter()
            .filter(|item| matches!(derive::signal(item, derive::linked_pr(item, &prs)), Signal::Drift(_)))
            .count();
        let open_prs = prs.iter().filter(|pr| board.repos.contains(&pr.repo)).count();
        let mut notes = Vec::new();
        if board.fuel() < LOW_FUEL {
            notes.push("low fuel");
        }
        if board.settings.is_none() {
            notes.push("not adopted");
        }
        println!(
            "{:<16} {:>6} {:>10} {:>9} {:>6}  {}",
            board.title,
            board.fuel(),
            board.items_in(Panel::InFlight).len(),
            open_prs,
            drift,
            notes.join(", ")
        );
    }
    println!("\n{} projects", boards.len());
    Ok(())
}

async fn board(github: GitHub, project: &str) -> Result<()> {
    let (board, prs) = tokio::try_join!(fetch::one_board(github, project), fetch::open_pull_requests(github))?;
    println!("{} (#{})", board.title, board.number);
    for panel in Panel::ALL {
        let items = board.items_in(panel);
        println!("\n{} · {}", panel.name(), items.len());
        let shown = if panel == Panel::Done { &items[items.len().saturating_sub(DONE_SHOWN)..] } else { &items[..] };
        for item in shown {
            println!("  {}", row(item, &prs));
        }
    }
    let without_status = board.items.iter().filter(|item| item.status().is_none()).count();
    if without_status > 0 {
        println!("\n{without_status} item(s) with no status are not shown");
    }
    Ok(())
}

fn row(item: &Item, prs: &[OpenPr]) -> String {
    let status = item.status().map_or("—", Status::name);
    let hint = match derive::signal(item, derive::linked_pr(item, prs)) {
        Signal::InStep => String::new(),
        Signal::Advance(next) => format!("  → {next}"),
        Signal::Drift(why) => format!("  ⚠ drift: {why}"),
    };
    format!("{:<10} {:<9} {}{hint}", item.label(), status, truncate(&item.title, 60))
}

async fn show(github: GitHub, id: &ShortId) -> Result<()> {
    let (boards, prs) = tokio::try_join!(fetch::all_boards(github), fetch::open_pull_requests(github))?;
    let (board, item) = locate(&boards, id)?;
    let body = actions::item_body(github, &item.id).await?;
    println!("{id} · {} · {}", board.title, item.status().map_or("no status", Status::name));
    println!("{}", item.title);
    if let Some(url) = &body.url {
        println!("{url}");
    }
    if let Some(pr) = derive::linked_pr(item, &prs) {
        println!("{}", pr.summary());
    }
    println!("\n{}", body.body);
    Ok(())
}

async fn copy(github: GitHub, id: &ShortId) -> Result<()> {
    let boards = fetch::all_boards(github).await?;
    let (board, item) = locate(&boards, id)?;
    let body = actions::item_body(github, &item.id).await?;
    let location = body.url.clone().unwrap_or_else(|| format!("draft on the {} board", board.title));
    println!("Work item {id} ({location})");
    println!("Title: {}", item.title);
    println!("Status: {}\n", item.status().map_or("none", Status::name));
    println!("{}\n", body.body.trim());
    println!("Before starting, run `unpivotal claim {id}`. Mention {id} in the PR title or body.");
    println!("If the item is not clear enough to finish without asking, say what is missing instead.");
    Ok(())
}

async fn claim(github: GitHub, id: &ShortId) -> Result<()> {
    let boards = fetch::all_boards(github).await?;
    let (board, item) = locate(&boards, id)?;
    actions::claim(github, board, item).await?;
    println!("{id} claimed: Started");
    Ok(())
}

async fn accept(github: GitHub, id: &ShortId) -> Result<()> {
    let is_terminal = std::io::stdin().is_terminal();
    let typed = if is_terminal { ask(&format!("Type {id} to accept it: "))? } else { String::new() };
    actions::confirm_accept(id, is_terminal, &typed)?;

    let (boards, prs) = tokio::try_join!(fetch::all_boards(github), fetch::open_pull_requests(github))?;
    let (board, item) = locate(&boards, id)?;
    actions::ensure_adopted(board)?;
    actions::set_status(github, board, item, Status::Done).await?;
    println!("{id} accepted: Done");
    if let Some(pr) = derive::linked_pr(item, &prs) {
        println!("its {} is still open; merge it", pr.summary());
    }
    Ok(())
}

async fn reject(github: GitHub, id: &ShortId, reason: &str) -> Result<()> {
    let boards = fetch::all_boards(github).await?;
    let (board, item) = locate(&boards, id)?;
    actions::ensure_adopted(board)?;
    actions::add_note(github, item, &format!("**Rejected:** {reason}")).await?;
    actions::set_status(github, board, item, Status::Started).await?;
    println!("{id} rejected: back to Started, reason written on it");
    Ok(())
}

async fn adopt_board(github: GitHub, query: &str, dry_run: bool, prefix: Option<String>) -> Result<()> {
    let boards = fetch::all_boards(github).await?;
    let board = boards
        .iter()
        .find(|board| board.matches(query))
        .with_context(|| format!("no open board named or numbered {query:?}"))?;
    let prefix = prefix
        .or_else(|| board.settings.as_ref().map(|s| s.prefix.clone()))
        .unwrap_or_else(|| adopt::default_prefix(&board.title));
    let taken_by = boards
        .iter()
        .find(|other| other.number != board.number && other.settings.as_ref().is_some_and(|s| s.prefix == prefix));

    let schema = actions::schema(github, board).await?;
    let plan = adopt::plan(board, &schema, &prefix);
    print_plan(board, &plan);

    if dry_run {
        println!("\nDRY RUN: 0 writes performed ({} planned)", plan.write_count());
        return Ok(());
    }
    if let Some(other) = taken_by {
        bail!("prefix {prefix} is already used by {:?}; pass --prefix", other.title);
    }
    let writes = adopt::apply(github, board, &schema, &plan).await?;
    println!("\nAPPLIED: {writes} writes");
    Ok(())
}

fn print_plan(board: &Board, plan: &adopt::Plan) {
    println!("adopt {} (#{}) with prefix {}", board.title, board.number, plan.prefix);
    if let Some(line) = &plan.readme_line {
        println!("  README: add line {line:?}");
    }
    if plan.create_short_id_field {
        println!("  field: create \"Short ID\"");
    }
    for status_move in &plan.moves {
        println!("  move {:?}: {} → {}", truncate(&status_move.title, 50), status_move.from, status_move.to_name);
    }
    if plan.options_change {
        let names: Vec<String> = plan
            .options
            .iter()
            .map(|o| if o.id.is_some() { o.name.clone() } else { format!("{} (new)", o.name) })
            .collect();
        println!("  Status options become: {}", names.join(" · "));
    }
    if !plan.dropped_options.is_empty() {
        println!("  options removed after their items move: {}", plan.dropped_options.join(", "));
    }
    if let (Some(first), Some(last)) = (plan.short_ids.first(), plan.short_ids.last()) {
        println!("  short IDs: {} items, {} … {}", plan.short_ids.len(), first.short_id, last.short_id);
    }
    for problem in &plan.unmapped {
        println!("  STOP: {problem}");
    }
}

fn locate<'a>(boards: &'a [Board], id: &ShortId) -> Result<(&'a Board, &'a Item)> {
    let board = boards
        .iter()
        .find(|board| board.settings.as_ref().is_some_and(|s| s.prefix == id.prefix))
        .with_context(|| format!("no adopted board uses the prefix {}", id.prefix))?;
    let item = board.find(id).with_context(|| format!("{id} is not on the {} board", board.title))?;
    Ok((board, item))
}

fn ask(prompt: &str) -> Result<String> {
    print!("{prompt}");
    std::io::stdout().flush()?;
    let mut answer = String::new();
    std::io::stdin().lock().read_line(&mut answer)?;
    Ok(answer)
}

fn truncate(text: &str, width: usize) -> String {
    if text.chars().count() <= width {
        return text.to_owned();
    }
    let cut: String = text.chars().take(width - 1).collect();
    format!("{cut}…")
}

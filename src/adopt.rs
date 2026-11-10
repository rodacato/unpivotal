use crate::actions::{self, Schema, StatusOption};
use crate::board::{Board, Content, Settings, ShortId, Status};
use crate::github::GitHub;
use anyhow::{Context, Result, bail};
use serde::Deserialize;
use serde_json::json;

#[derive(Debug, Clone)]
pub struct StatusMove {
    pub item_id: String,
    pub title: String,
    pub from: String,
    pub to_option_id: String,
    pub to_name: String,
}

#[derive(Debug, Clone)]
pub struct ShortIdAssignment {
    pub item_id: String,
    pub title: String,
    pub short_id: ShortId,
}

#[derive(Debug, Clone)]
pub struct Plan {
    pub prefix: String,
    pub readme_line: Option<String>,
    pub create_short_id_field: bool,
    pub moves: Vec<StatusMove>,
    pub options: Vec<StatusOption>,
    pub options_change: bool,
    pub dropped_options: Vec<String>,
    pub short_ids: Vec<ShortIdAssignment>,
    pub unmapped: Vec<String>,
}

impl Plan {
    pub fn write_count(&self) -> usize {
        usize::from(self.readme_line.is_some())
            + usize::from(self.create_short_id_field)
            + self.moves.len()
            + usize::from(self.options_change)
            + self.short_ids.len()
    }
}

pub fn default_prefix(title: &str) -> String {
    title
        .chars()
        .filter(|c| c.is_ascii_alphabetic())
        .take(3)
        .collect::<String>()
        .to_ascii_uppercase()
}

/// The statuses that several old options collapse into keep the option whose name is closest,
/// so items on that option keep their value through the rename; the rest are moved onto it first.
pub fn plan(board: &Board, schema: &Schema, prefix: &str) -> Plan {
    let mut options = Vec::new();
    let mut moves = Vec::new();
    let mut dropped_options = Vec::new();

    for target in Status::ALL {
        let candidates: Vec<&StatusOption> = schema
            .status_options
            .iter()
            .filter(|option| Status::from_option_name(&option.name) == Some(target))
            .collect();
        let kept = candidates
            .iter()
            .find(|option| option.name.eq_ignore_ascii_case(target.name()))
            .or(candidates.first())
            .copied();

        for merged in candidates.iter().filter(|option| Some(**option) != kept) {
            dropped_options.push(merged.name.clone());
            let Some(kept) = kept else { continue };
            for item in board.items.iter().filter(|i| i.status_option.as_deref() == Some(&merged.name)) {
                moves.push(StatusMove {
                    item_id: item.id.clone(),
                    title: item.title.clone(),
                    from: merged.name.clone(),
                    to_option_id: kept.id.clone().unwrap_or_default(),
                    to_name: kept.name.clone(),
                });
            }
        }

        options.push(StatusOption {
            id: kept.and_then(|option| option.id.clone()),
            name: target.name().to_owned(),
            color: kept.map_or_else(|| default_color(target).to_owned(), |o| o.color.clone()),
            description: description(target).to_owned(),
        });
    }

    let mut unmapped = Vec::new();
    for option in schema.status_options.iter().filter(|o| Status::from_option_name(&o.name).is_none()) {
        let users: Vec<&str> = board
            .items
            .iter()
            .filter(|item| item.status_option.as_deref() == Some(&option.name))
            .map(|item| item.title.as_str())
            .collect();
        if users.is_empty() {
            dropped_options.push(option.name.clone());
        } else {
            unmapped.push(format!("{} item(s) on option {:?}, which maps to no status", users.len(), option.name));
        }
    }

    let current_names: Vec<&str> = schema.status_options.iter().map(|o| o.name.as_str()).collect();
    let target_names: Vec<&str> = options.iter().map(|o| o.name.as_str()).collect();

    Plan {
        prefix: prefix.to_owned(),
        readme_line: board.settings.is_none().then(|| Settings { prefix: prefix.to_owned() }.readme_line()),
        create_short_id_field: schema.short_id_field_id.is_none(),
        moves,
        options_change: current_names != target_names,
        options,
        dropped_options,
        short_ids: short_id_assignments(board, prefix),
        unmapped,
    }
}

fn short_id_assignments(board: &Board, prefix: &str) -> Vec<ShortIdAssignment> {
    let mut next = board.highest_short_id() + 1;
    let mut assignments = Vec::new();
    for item in &board.items {
        let needs_one = item.short_id.is_none()
            && item.status() != Some(Status::Done)
            && item.content != Content::Hidden;
        if needs_one {
            assignments.push(ShortIdAssignment {
                item_id: item.id.clone(),
                title: item.title.clone(),
                short_id: ShortId { prefix: prefix.to_owned(), number: next },
            });
            next += 1;
        }
    }
    assignments
}

fn default_color(status: Status) -> &'static str {
    match status {
        Status::Icebox => "GRAY",
        Status::Ready => "GREEN",
        Status::Started => "YELLOW",
        Status::Finished => "BLUE",
        Status::Delivered => "ORANGE",
        Status::Done => "PURPLE",
    }
}

fn description(status: Status) -> &'static str {
    match status {
        Status::Icebox => "Not ready for an agent yet: ideas, findings, one-liners.",
        Status::Ready => "Agent-ready: an agent can take it and finish without asking.",
        Status::Started => "Claimed: someone is working on it.",
        Status::Finished => "A PR is open.",
        Status::Delivered => "Reviewed by a second session, comments addressed. Waiting for a person.",
        Status::Done => "Accepted by a person.",
    }
}

pub async fn apply(github: GitHub, board: &Board, schema: &Schema, plan: &Plan) -> Result<usize> {
    if !plan.unmapped.is_empty() {
        bail!("not applying: {}", plan.unmapped.join("; "));
    }
    let mut writes = 0;

    let short_id_field = match &schema.short_id_field_id {
        Some(id) => id.clone(),
        None => {
            writes += 1;
            create_short_id_field(github, &board.id).await?
        }
    };
    if let Some(line) = &plan.readme_line {
        update_readme(github, &board.id, &format!("{line}\n\n{}", board.readme)).await?;
        writes += 1;
    }
    for status_move in &plan.moves {
        actions::set_single_select(github, &board.id, &status_move.item_id, &schema.status_field_id, &status_move.to_option_id)
            .await?;
        writes += 1;
    }
    if plan.options_change {
        update_status_options(github, &schema.status_field_id, &plan.options).await?;
        writes += 1;
    }
    for assignment in &plan.short_ids {
        actions::set_text(github, &board.id, &assignment.item_id, &short_id_field, &assignment.short_id.to_string())
            .await?;
        writes += 1;
    }
    Ok(writes)
}

#[derive(Deserialize)]
struct CreatedField {
    #[serde(rename = "createProjectV2Field")]
    created: CreatedFieldPayload,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreatedFieldPayload {
    project_v2_field: FieldWithId,
}

#[derive(Deserialize)]
struct FieldWithId {
    id: String,
}

async fn create_short_id_field(github: GitHub, board_id: &str) -> Result<String> {
    let response: CreatedField = github
        .query(
            "mutation($board: ID!) { createProjectV2Field(input: {projectId: $board, dataType: TEXT, name: \"Short ID\"}) {
               projectV2Field { ... on ProjectV2Field { id } } } }",
            json!({ "board": board_id }),
        )
        .await
        .context("creating the Short ID field")?;
    Ok(response.created.project_v2_field.id)
}

async fn update_readme(github: GitHub, board_id: &str, readme: &str) -> Result<()> {
    github
        .mutate(
            "mutation($board: ID!, $readme: String!) {
               updateProjectV2(input: {projectId: $board, readme: $readme}) { clientMutationId } }",
            json!({ "board": board_id, "readme": readme }),
        )
        .await
        .context("writing the board README")
}

/// GitHub replaces the whole option list: an option sent without its id is a new option, and an
/// option left out is deleted along with every value that used it.
async fn update_status_options(github: GitHub, field_id: &str, options: &[StatusOption]) -> Result<()> {
    let options: Vec<_> = options
        .iter()
        .map(|option| {
            let mut input = json!({ "name": option.name, "color": option.color, "description": option.description });
            if let Some(id) = &option.id {
                input["id"] = json!(id);
            }
            input
        })
        .collect();
    github
        .mutate(
            "mutation($field: ID!, $options: [ProjectV2SingleSelectFieldOptionInput!]) {
               updateProjectV2Field(input: {fieldId: $field, singleSelectOptions: $options}) { clientMutationId } }",
            json!({ "field": field_id, "options": options }),
        )
        .await
        .context("rewriting the Status options")
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::board::Item;

    fn option(id: &str, name: &str) -> StatusOption {
        StatusOption {
            id: Some(id.to_owned()),
            name: name.to_owned(),
            color: "GRAY".to_owned(),
            description: String::new(),
        }
    }

    fn item(id: &str, status: &str) -> Item {
        Item {
            id: id.to_owned(),
            title: format!("item {id}"),
            status_option: Some(status.to_owned()),
            short_id: None,
            area: None,
            kind: None,
            content: Content::Draft { draft_id: format!("DI_{id}") },
        }
    }

    fn six_stage_board(items: Vec<Item>) -> (Board, Schema) {
        let board = Board {
            id: "PVT_1".to_owned(),
            number: 12,
            title: "Knotty".to_owned(),
            readme: String::new(),
            settings: None,
            repos: vec![],
            items,
        };
        let schema = Schema {
            status_field_id: "PVTSSF_1".to_owned(),
            status_options: vec![
                option("a", "Draft"),
                option("b", "Researching"),
                option("c", "Ready"),
                option("d", "In progress"),
                option("e", "Blocked"),
                option("f", "Done"),
            ],
            short_id_field_id: None,
        };
        (board, schema)
    }

    #[test]
    fn merged_options_move_their_items_before_the_rename() {
        let (board, schema) = six_stage_board(vec![item("1", "Researching"), item("2", "Blocked")]);
        let plan = plan(&board, &schema, "KNT");

        let moved: Vec<(&str, &str)> =
            plan.moves.iter().map(|m| (m.from.as_str(), m.to_name.as_str())).collect();
        assert_eq!(moved, [("Researching", "Draft"), ("Blocked", "In progress")]);
    }

    #[test]
    fn surviving_options_keep_their_ids_so_assignments_survive() {
        let (board, schema) = six_stage_board(vec![]);
        let plan = plan(&board, &schema, "KNT");

        let ids: Vec<(&str, Option<&str>)> =
            plan.options.iter().map(|o| (o.name.as_str(), o.id.as_deref())).collect();
        assert_eq!(
            ids,
            [
                ("Icebox", Some("a")),
                ("Ready", Some("c")),
                ("Started", Some("d")),
                ("Finished", None),
                ("Delivered", None),
                ("Done", Some("f")),
            ]
        );
    }

    #[test]
    fn short_ids_follow_position_and_skip_done_items() {
        let (board, schema) = six_stage_board(vec![item("1", "Ready"), item("2", "Done"), item("3", "Draft")]);
        let plan = plan(&board, &schema, "KNT");

        let ids: Vec<String> = plan.short_ids.iter().map(|a| a.short_id.to_string()).collect();
        assert_eq!(ids, ["KNT-1", "KNT-2"]);
    }

    #[test]
    fn an_unknown_option_in_use_blocks_the_plan() {
        let (board, mut schema) = six_stage_board(vec![item("1", "Waiting on vendor")]);
        schema.status_options.push(option("g", "Waiting on vendor"));
        let plan = plan(&board, &schema, "KNT");

        assert_eq!(plan.unmapped.len(), 1);
    }

    #[test]
    fn an_adopted_board_needs_no_writes() {
        let (mut board, mut schema) = six_stage_board(vec![]);
        board.settings = Some(Settings { prefix: "KNT".to_owned() });
        schema.short_id_field_id = Some("PVTF_1".to_owned());
        schema.status_options = Status::ALL.iter().map(|s| option(s.name(), s.name())).collect();

        assert_eq!(plan(&board, &schema, "KNT").write_count(), 0);
    }
}

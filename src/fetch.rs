use crate::board::{Board, Content, Item, Settings};
use crate::derive::OpenPr;
use crate::github::GitHub;
use anyhow::{Context, Result};
use serde::Deserialize;
use serde::de::DeserializeOwned;
use serde_json::json;
use std::collections::HashMap;
use tokio::task::JoinSet;

pub async fn all_boards(github: GitHub) -> Result<Vec<Board>> {
    let summaries = board_summaries(github).await?;
    let mut loads = JoinSet::new();
    for summary in summaries {
        loads.spawn(async move { board_with_items(github, summary).await });
    }
    let mut boards = Vec::new();
    while let Some(loaded) = loads.join_next().await {
        boards.push(loaded.context("a board load crashed")??);
    }
    boards.sort_by_key(|board| board.number);
    Ok(boards)
}

pub async fn one_board(github: GitHub, query: &str) -> Result<Board> {
    let summary = board_summaries(github)
        .await?
        .into_iter()
        .find(|summary| summary.matches(query))
        .with_context(|| format!("no open board named or numbered {query:?}"))?;
    board_with_items(github, summary).await
}

#[derive(Deserialize)]
struct ViewerBoards {
    viewer: Viewer,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Viewer {
    projects_v2: Nodes<BoardSummary>,
}

#[derive(Deserialize)]
struct Nodes<T> {
    nodes: Vec<T>,
}

#[derive(Deserialize, Clone)]
struct BoardSummary {
    id: String,
    number: u32,
    title: String,
    closed: bool,
    readme: Option<String>,
}

impl BoardSummary {
    fn matches(&self, query: &str) -> bool {
        self.title.eq_ignore_ascii_case(query) || self.number.to_string() == query
    }
}

async fn board_summaries(github: GitHub) -> Result<Vec<BoardSummary>> {
    let response: ViewerBoards = github
        .query(
            "query { viewer { projectsV2(first: 50) { nodes { id number title closed readme } } } }",
            json!({}),
        )
        .await
        .context("listing your boards")?;
    Ok(response
        .viewer
        .projects_v2
        .nodes
        .into_iter()
        .filter(|summary| !summary.closed)
        .collect())
}

const ITEMS_QUERY: &str = "query($id: ID!, $filter: String!, $after: String) { node(id: $id) { ... on ProjectV2 {
  repositories(first: 20) { nodes { nameWithOwner } }
  items(first: 100, after: $after, query: $filter, orderBy: {field: POSITION, direction: ASC}) {
    pageInfo { hasNextPage endCursor }
    nodes { id
      status: fieldValueByName(name: \"Status\") { ... on ProjectV2ItemFieldSingleSelectValue { name } }
      shortId: fieldValueByName(name: \"Short ID\") { ... on ProjectV2ItemFieldTextValue { text } }
      area: fieldValueByName(name: \"Area\") { ... on ProjectV2ItemFieldSingleSelectValue { name } }
      kind: fieldValueByName(name: \"Kind\") { ... on ProjectV2ItemFieldSingleSelectValue { name } }
      content { __typename
        ... on DraftIssue { id title }
        ... on Issue { id title number state repository { nameWithOwner } labels(first: 10) { nodes { name } } }
        ... on PullRequest { title number state repository { nameWithOwner } } } } } } } }";

#[derive(Deserialize)]
struct ItemsPage {
    node: ItemsNode,
}

#[derive(Deserialize)]
struct ItemsNode {
    repositories: Nodes<RepoName>,
    items: Page<ItemDto>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct RepoName {
    name_with_owner: String,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Page<T> {
    page_info: PageInfo,
    nodes: Vec<T>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct PageInfo {
    has_next_page: bool,
    end_cursor: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ItemDto {
    id: String,
    status: Option<NamedValue>,
    short_id: Option<TextValue>,
    area: Option<NamedValue>,
    kind: Option<NamedValue>,
    content: Option<ContentDto>,
}

#[derive(Deserialize)]
struct NamedValue {
    name: Option<String>,
}

#[derive(Deserialize)]
struct TextValue {
    text: Option<String>,
}

#[derive(Deserialize)]
#[serde(tag = "__typename")]
enum ContentDto {
    DraftIssue {
        id: String,
        title: String,
    },
    Issue {
        id: String,
        title: String,
        number: u32,
        state: String,
        repository: RepoName,
        labels: Nodes<LabelName>,
    },
    PullRequest {
        title: String,
        number: u32,
        state: String,
        repository: RepoName,
    },
    #[serde(other)]
    Other,
}

#[derive(Deserialize)]
struct LabelName {
    name: String,
}

/// Done items are most of a board, so they page in parallel with the rest instead of after it.
async fn board_with_items(github: GitHub, summary: BoardSummary) -> Result<Board> {
    let ((mut items, repos), (done, _)) = tokio::try_join!(
        items_matching(github, &summary, "-status:Done"),
        items_matching(github, &summary, "status:Done"),
    )?;
    items.extend(done);

    let readme = summary.readme.unwrap_or_default();
    Ok(Board {
        id: summary.id,
        number: summary.number,
        title: summary.title,
        settings: Settings::from_readme(&readme),
        readme,
        repos,
        items,
    })
}

async fn items_matching(github: GitHub, summary: &BoardSummary, filter: &str) -> Result<(Vec<Item>, Vec<String>)> {
    let mut items = Vec::new();
    let mut repos = Vec::new();
    let mut after: Option<String> = None;
    loop {
        let page: ItemsPage = github
            .query(ITEMS_QUERY, json!({ "id": summary.id, "filter": filter, "after": after }))
            .await
            .with_context(|| format!("reading the items of board {:?}", summary.title))?;
        if repos.is_empty() {
            repos = page.node.repositories.nodes.into_iter().map(|r| r.name_with_owner).collect();
        }
        items.extend(page.node.items.nodes.into_iter().map(to_item));
        if !page.node.items.page_info.has_next_page {
            return Ok((items, repos));
        }
        after = page.node.items.page_info.end_cursor;
    }
}

fn to_item(dto: ItemDto) -> Item {
    let (title, content) = match dto.content {
        Some(ContentDto::DraftIssue { id, title }) => (title, Content::Draft { draft_id: id }),
        Some(ContentDto::Issue { id, title, number, state, repository, labels }) => (
            title,
            Content::Issue {
                node_id: id,
                repo: repository.name_with_owner,
                number,
                closed: state != "OPEN",
                labels: labels.nodes.into_iter().map(|l| l.name).collect(),
            },
        ),
        Some(ContentDto::PullRequest { title, number, state, repository }) => (
            title,
            Content::PullRequest { repo: repository.name_with_owner, number, closed: state != "OPEN" },
        ),
        Some(ContentDto::Other) | None => (String::new(), Content::Hidden),
    };
    Item {
        id: dto.id,
        title,
        status_option: dto.status.and_then(|v| v.name),
        short_id: dto.short_id.and_then(|v| v.text).and_then(|text| text.parse().ok()),
        area: dto.area.and_then(|v| v.name),
        kind: dto.kind.and_then(|v| v.name),
        content,
    }
}

const OPEN_PRS_SEARCH: &str = "is:pr is:open user:@me";

const PRS_QUERY: &str = "query($q: String!, $after: String) {
  search(query: $q, type: ISSUE, first: 100, after: $after) {
    pageInfo { hasNextPage endCursor }
    nodes { ... on PullRequest { number title body isDraft
      repository { nameWithOwner } author { login }
      reviews(first: 20) { nodes { author { login } } }
      reviewThreads(first: 50) { nodes { isResolved } }
      closingIssuesReferences(first: 5) { nodes { number repository { nameWithOwner } } } } } } }";

const CHECKS_QUERY: &str = "query($q: String!, $after: String) {
  search(query: $q, type: ISSUE, first: 100, after: $after) {
    pageInfo { hasNextPage endCursor }
    nodes { ... on PullRequest { number repository { nameWithOwner }
      commits(last: 1) { nodes { commit { statusCheckRollup { state } } } } } } } }";

#[derive(Deserialize)]
struct SearchPage<T> {
    search: Page<T>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct PrDto {
    number: u32,
    title: String,
    body: String,
    is_draft: bool,
    repository: RepoName,
    author: Option<Login>,
    reviews: Nodes<Authored>,
    review_threads: Nodes<Thread>,
    closing_issues_references: Nodes<IssueRef>,
}

#[derive(Deserialize)]
struct ChecksDto {
    number: u32,
    repository: RepoName,
    commits: Nodes<CommitNode>,
}

#[derive(Deserialize)]
struct Login {
    login: String,
}

#[derive(Deserialize)]
struct Authored {
    author: Option<Login>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Thread {
    is_resolved: bool,
}

#[derive(Deserialize)]
struct CommitNode {
    commit: Commit,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Commit {
    status_check_rollup: Option<Rollup>,
}

#[derive(Deserialize)]
struct Rollup {
    state: String,
}

#[derive(Deserialize)]
struct IssueRef {
    number: u32,
    repository: RepoName,
}

/// CI status is the slowest part of the search, so it is fetched in parallel and joined back.
pub async fn open_pull_requests(github: GitHub) -> Result<Vec<OpenPr>> {
    let (prs, checks) = tokio::try_join!(
        search_all::<PrDto>(github, PRS_QUERY),
        search_all::<ChecksDto>(github, CHECKS_QUERY),
    )
    .context("searching your open pull requests")?;

    let mut check_by_pr: HashMap<(String, u32), String> = HashMap::new();
    for dto in checks {
        if let Some(state) = latest_check_state(dto.commits) {
            check_by_pr.insert((dto.repository.name_with_owner, dto.number), state);
        }
    }

    let mut open = Vec::new();
    for dto in prs {
        let checks = check_by_pr.remove(&(dto.repository.name_with_owner.clone(), dto.number));
        open.push(to_open_pr(dto, checks));
    }
    Ok(open)
}

async fn search_all<T: DeserializeOwned>(github: GitHub, query: &str) -> Result<Vec<T>> {
    let mut nodes = Vec::new();
    let mut after: Option<String> = None;
    loop {
        let page: SearchPage<T> = github
            .query(query, json!({ "q": OPEN_PRS_SEARCH, "after": after }))
            .await?;
        nodes.extend(page.search.nodes);
        if !page.search.page_info.has_next_page {
            return Ok(nodes);
        }
        after = page.search.page_info.end_cursor;
    }
}

fn latest_check_state(commits: Nodes<CommitNode>) -> Option<String> {
    let latest = commits.nodes.into_iter().next()?;
    latest.commit.status_check_rollup.map(|rollup| rollup.state)
}

fn to_open_pr(dto: PrDto, checks: Option<String>) -> OpenPr {
    OpenPr {
        repo: dto.repository.name_with_owner,
        number: dto.number,
        title: dto.title,
        body: dto.body,
        author: dto.author.map(|a| a.login).unwrap_or_default(),
        is_draft: dto.is_draft,
        reviewers: dto.reviews.nodes.into_iter().filter_map(|r| r.author).map(|a| a.login).collect(),
        unresolved_threads: dto.review_threads.nodes.iter().filter(|t| !t.is_resolved).count(),
        checks,
        closes: dto
            .closing_issues_references
            .nodes
            .into_iter()
            .map(|issue| (issue.repository.name_with_owner, issue.number))
            .collect(),
    }
}

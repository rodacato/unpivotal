use crate::board::{Board, Content, Item, Settings, ShortId, Status};
use crate::github::GitHub;
use anyhow::{Context, Result, bail};
use serde::Deserialize;
use serde_json::json;

pub fn ensure_adopted(board: &Board) -> Result<&Settings> {
    board.settings.as_ref().with_context(|| {
        format!(
            "board {:?} is not adopted, so unpivotal does not write to it; see `unpivotal adopt {} --dry-run`",
            board.title, board.number
        )
    })
}

/// A security item stays a draft forever: converting it would publish the weakness (N1).
pub fn ensure_convertible(item: &Item) -> Result<()> {
    if item.is_security() {
        bail!("{} is a security item; it stays a draft and is never converted", item.label());
    }
    match item.content {
        Content::Draft { .. } => Ok(()),
        _ => bail!("{} is not a draft; there is nothing to convert", item.label()),
    }
}

/// Only a person accepts (N3): agents run without a terminal, and the ID must be typed again.
pub fn confirm_accept(id: &ShortId, stdin_is_terminal: bool, typed: &str) -> Result<()> {
    if !stdin_is_terminal {
        bail!("accept needs an interactive terminal: only a person accepts, agents stop at Delivered");
    }
    if typed.trim() != id.to_string() {
        bail!("you typed {:?}, not {id}; nothing changed", typed.trim());
    }
    Ok(())
}

pub async fn claim(github: GitHub, board: &Board, item: &Item) -> Result<()> {
    ensure_adopted(board)?;
    ensure_claimable(item)?;
    set_status(github, board, item, Status::Started).await?;
    assign_to_me(github, item).await
}

pub fn ensure_claimable(item: &Item) -> Result<()> {
    match item.status() {
        Some(Status::Icebox | Status::Ready) | None => Ok(()),
        Some(status) => bail!("{} is already {status}; another session has it", item.label()),
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct StatusOption {
    pub id: Option<String>,
    pub name: String,
    pub color: String,
    pub description: String,
}

#[derive(Debug, Clone)]
pub struct Schema {
    pub status_field_id: String,
    pub status_options: Vec<StatusOption>,
    pub short_id_field_id: Option<String>,
}

impl Schema {
    pub fn option_for(&self, status: Status) -> Result<&StatusOption> {
        self.status_options
            .iter()
            .find(|option| option.name == status.name())
            .with_context(|| format!("the board has no {status} option; adopt it first"))
    }
}

#[derive(Deserialize)]
struct SchemaResponse {
    node: SchemaNode,
}

#[derive(Deserialize)]
struct SchemaNode {
    fields: FieldList,
}

#[derive(Deserialize)]
struct FieldList {
    nodes: Vec<FieldDto>,
}

#[derive(Deserialize)]
struct FieldDto {
    id: Option<String>,
    name: Option<String>,
    options: Option<Vec<StatusOption>>,
}

/// Lists every field instead of asking for one by name: `field(name:)` errors when it is missing.
pub async fn schema(github: GitHub, board: &Board) -> Result<Schema> {
    let response: SchemaResponse = github
        .query(
            "query($id: ID!) { node(id: $id) { ... on ProjectV2 { fields(first: 50) { nodes {
               ... on ProjectV2Field { id name }
               ... on ProjectV2SingleSelectField { id name options { id name color description } } } } } } }",
            json!({ "id": board.id }),
        )
        .await
        .with_context(|| format!("reading the fields of board {:?}", board.title))?;

    let fields = response.node.fields.nodes;
    let named = |name: &str| fields.iter().find(|field| field.name.as_deref() == Some(name));
    let status = named("Status").context("the board has no Status field")?;
    Ok(Schema {
        status_field_id: status.id.clone().context("the Status field has no id")?,
        status_options: status.options.clone().context("the Status field is not single-select")?,
        short_id_field_id: named("Short ID").and_then(|field| field.id.clone()),
    })
}

pub async fn set_status(github: GitHub, board: &Board, item: &Item, status: Status) -> Result<()> {
    let schema = schema(github, board).await?;
    let option = schema.option_for(status)?;
    let option_id = option.id.as_deref().context("the status option has no id")?;
    set_single_select(github, &board.id, &item.id, &schema.status_field_id, option_id).await
}

pub async fn set_single_select(
    github: GitHub,
    board_id: &str,
    item_id: &str,
    field_id: &str,
    option_id: &str,
) -> Result<()> {
    github
        .mutate(
            "mutation($board: ID!, $item: ID!, $field: ID!, $option: String!) {
               updateProjectV2ItemFieldValue(input: {projectId: $board, itemId: $item, fieldId: $field,
                 value: {singleSelectOptionId: $option}}) { clientMutationId } }",
            json!({ "board": board_id, "item": item_id, "field": field_id, "option": option_id }),
        )
        .await
        .context("setting a status")
}

pub async fn set_text(github: GitHub, board_id: &str, item_id: &str, field_id: &str, text: &str) -> Result<()> {
    github
        .mutate(
            "mutation($board: ID!, $item: ID!, $field: ID!, $text: String!) {
               updateProjectV2ItemFieldValue(input: {projectId: $board, itemId: $item, fieldId: $field,
                 value: {text: $text}}) { clientMutationId } }",
            json!({ "board": board_id, "item": item_id, "field": field_id, "text": text }),
        )
        .await
        .context("setting a text field")
}

pub async fn assign_to_me(github: GitHub, item: &Item) -> Result<()> {
    let me = viewer_id(github).await?;
    match &item.content {
        Content::Draft { draft_id } => github
            .mutate(
                "mutation($draft: ID!, $me: ID!) {
                   updateProjectV2DraftIssue(input: {draftIssueId: $draft, assigneeIds: [$me]}) { clientMutationId } }",
                json!({ "draft": draft_id, "me": me }),
            )
            .await
            .context("assigning the draft"),
        Content::Issue { node_id, .. } => github
            .mutate(
                "mutation($issue: ID!, $me: ID!) {
                   addAssigneesToAssignable(input: {assignableId: $issue, assigneeIds: [$me]}) { clientMutationId } }",
                json!({ "issue": node_id, "me": me }),
            )
            .await
            .context("assigning the issue"),
        Content::PullRequest { .. } | Content::Hidden => Ok(()),
    }
}

pub async fn add_note(github: GitHub, item: &Item, note: &str) -> Result<()> {
    match &item.content {
        Content::Issue { node_id, .. } => github
            .mutate(
                "mutation($subject: ID!, $body: String!) {
                   addComment(input: {subjectId: $subject, body: $body}) { clientMutationId } }",
                json!({ "subject": node_id, "body": note }),
            )
            .await
            .context("commenting on the issue"),
        Content::Draft { draft_id } => {
            let body = item_body(github, &item.id).await?.body;
            github
                .mutate(
                    "mutation($draft: ID!, $body: String!) {
                       updateProjectV2DraftIssue(input: {draftIssueId: $draft, body: $body}) { clientMutationId } }",
                    json!({ "draft": draft_id, "body": format!("{body}\n\n{note}") }),
                )
                .await
                .context("appending to the draft")
        }
        Content::PullRequest { .. } | Content::Hidden => bail!("{} cannot take a note", item.label()),
    }
}

pub struct ItemBody {
    pub body: String,
    pub url: Option<String>,
}

#[derive(Deserialize)]
struct BodyResponse {
    node: BodyNode,
}

#[derive(Deserialize)]
struct BodyNode {
    content: Option<BodyContent>,
}

#[derive(Deserialize)]
struct BodyContent {
    body: Option<String>,
    url: Option<String>,
}

pub async fn item_body(github: GitHub, item_id: &str) -> Result<ItemBody> {
    let response: BodyResponse = github
        .query(
            "query($id: ID!) { node(id: $id) { ... on ProjectV2Item { content {
               ... on DraftIssue { body } ... on Issue { body url } ... on PullRequest { body url } } } } }",
            json!({ "id": item_id }),
        )
        .await
        .context("reading the item's body")?;
    let content = response.node.content;
    Ok(ItemBody {
        body: content.as_ref().and_then(|c| c.body.clone()).unwrap_or_default(),
        url: content.and_then(|c| c.url),
    })
}

#[derive(Deserialize)]
struct AddedDraft {
    #[serde(rename = "addProjectV2DraftIssue")]
    added: AddedItem,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct AddedItem {
    project_item: ItemId,
}

#[derive(Deserialize)]
struct ItemId {
    id: String,
}

pub async fn add_draft(github: GitHub, board_id: &str, title: &str) -> Result<String> {
    let response: AddedDraft = github
        .query(
            "mutation($board: ID!, $title: String!) {
               addProjectV2DraftIssue(input: {projectId: $board, title: $title}) { projectItem { id } } }",
            json!({ "board": board_id, "title": title }),
        )
        .await
        .context("adding a draft")?;
    Ok(response.added.project_item.id)
}

pub async fn delete_item(github: GitHub, board_id: &str, item_id: &str) -> Result<()> {
    github
        .mutate(
            "mutation($board: ID!, $item: ID!) {
               deleteProjectV2Item(input: {projectId: $board, itemId: $item}) { deletedItemId } }",
            json!({ "board": board_id, "item": item_id }),
        )
        .await
        .context("deleting an item")
}

#[derive(Deserialize)]
struct ViewerId {
    viewer: IdOnly,
}

#[derive(Deserialize)]
struct IdOnly {
    id: String,
}

async fn viewer_id(github: GitHub) -> Result<String> {
    let response: ViewerId = github.query("query { viewer { id } }", json!({})).await?;
    Ok(response.viewer.id)
}

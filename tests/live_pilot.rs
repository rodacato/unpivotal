//! Runs against the real `unpivotal` pilot board through `gh`; ignored unless asked for.

use anyhow::{Context, Result};
use unpivotal::actions;
use unpivotal::board::{ShortId, Status};
use unpivotal::fetch;
use unpivotal::github::GitHub;

const PILOT_BOARD: &str = "unpivotal";

#[tokio::test]
#[ignore = "writes to the live pilot board"]
async fn a_new_draft_gets_a_short_id_and_is_claimed() -> Result<()> {
    let github = GitHub;
    let board = fetch::one_board(github, PILOT_BOARD).await?;
    let settings = actions::ensure_adopted(&board)?.clone();
    let schema = actions::schema(github, &board).await?;
    let short_id_field = schema.short_id_field_id.clone().context("pilot has no Short ID field")?;
    let short_id = ShortId { prefix: settings.prefix, number: board.highest_short_id() + 1 };

    let item_id = actions::add_draft(github, &board.id, "live pilot: claim round trip").await?;
    let outcome = claim_round_trip(github, &short_id, &item_id, &short_id_field, &board.id).await;
    actions::delete_item(github, &board.id, &item_id).await?;
    outcome
}

async fn claim_round_trip(
    github: GitHub,
    short_id: &ShortId,
    item_id: &str,
    short_id_field: &str,
    board_id: &str,
) -> Result<()> {
    actions::set_text(github, board_id, item_id, short_id_field, &short_id.to_string()).await?;

    let board = fetch::one_board(github, PILOT_BOARD).await?;
    let item = board.find(short_id).context("the new short ID does not read back")?;
    actions::claim(github, &board, item).await?;

    let board = fetch::one_board(github, PILOT_BOARD).await?;
    let item = board.find(short_id).context("the item disappeared after claiming")?;
    assert_eq!(item.status(), Some(Status::Started));
    assert!(actions::ensure_claimable(item).is_err(), "a second session must not claim it again");
    Ok(())
}

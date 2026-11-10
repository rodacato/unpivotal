use unpivotal::actions::{confirm_accept, ensure_convertible};
use unpivotal::board::{Content, Item, ShortId};
use unpivotal::derive::{OpenPr, Signal, signal};

fn draft(area: &str, status: &str) -> Item {
    Item {
        id: "PVTI_1".to_owned(),
        title: "Session tokens are logged in plain text".to_owned(),
        status_option: Some(status.to_owned()),
        short_id: Some("SHL-7".parse().unwrap()),
        area: Some(area.to_owned()),
        kind: None,
        content: Content::Draft { draft_id: "DI_1".to_owned() },
    }
}

fn open_pr_mentioning(id: &str) -> OpenPr {
    OpenPr {
        repo: "me/shellm".to_owned(),
        number: 41,
        title: format!("fix: {id}"),
        body: String::new(),
        author: "agent-bot".to_owned(),
        is_draft: false,
        reviewers: vec![],
        unresolved_threads: 0,
        checks: Some("SUCCESS".to_owned()),
        closes: vec![],
    }
}

#[test]
fn security_item_is_never_converted() {
    assert!(ensure_convertible(&draft("Security", "Ready")).is_err());
    assert!(ensure_convertible(&draft("API", "Ready")).is_ok());
}

#[test]
fn agent_cannot_accept() {
    let id: ShortId = "SHL-7".parse().unwrap();
    assert!(confirm_accept(&id, false, "SHL-7").is_err(), "no terminal means an agent");
    assert!(confirm_accept(&id, true, "SHL-8").is_err(), "the typed ID must match");
    assert!(confirm_accept(&id, true, "SHL-7\n").is_ok());
}

#[test]
fn manual_move_survives_sync() {
    let pr = open_pr_mentioning("SHL-7");
    for manual_status in ["Done", "Ready", "Icebox"] {
        let outcome = signal(&draft("API", manual_status), Some(&pr));
        assert!(
            matches!(outcome, Signal::Drift(_)),
            "a manual {manual_status} must be reported as drift, never overwritten; got {outcome:?}"
        );
    }
}

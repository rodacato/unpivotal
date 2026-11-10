use crate::board::{Content, Item, ShortId, Status};

#[derive(Debug, Clone)]
pub struct OpenPr {
    pub repo: String,
    pub number: u32,
    pub title: String,
    pub body: String,
    pub author: String,
    pub is_draft: bool,
    pub reviewers: Vec<String>,
    pub unresolved_threads: usize,
    pub checks: Option<String>,
    pub closes: Vec<(String, u32)>,
}

impl OpenPr {
    pub fn status(&self) -> Status {
        let reviewed_by_someone_else = self.reviewers.iter().any(|login| *login != self.author);
        if !self.is_draft && reviewed_by_someone_else && self.unresolved_threads == 0 {
            Status::Delivered
        } else {
            Status::Finished
        }
    }

    pub fn mentions(&self, id: &ShortId) -> bool {
        let needle = id.to_string();
        contains_whole_id(&self.title, &needle) || contains_whole_id(&self.body, &needle)
    }

    pub fn summary(&self) -> String {
        let draft = if self.is_draft { " draft" } else { "" };
        let checks = self.checks.as_deref().unwrap_or("no checks");
        format!(
            "PR #{}{draft} · {checks} · {} review(s) · {} unresolved",
            self.number,
            self.reviewers.len(),
            self.unresolved_threads
        )
    }
}

/// `KNT-1` must not match inside `KNT-12` or `XKNT-1`.
fn contains_whole_id(text: &str, needle: &str) -> bool {
    text.match_indices(needle).any(|(start, _)| {
        let before = text[..start].chars().next_back();
        let after = text[start + needle.len()..].chars().next();
        !before.is_some_and(|c| c.is_ascii_alphanumeric())
            && !after.is_some_and(|c| c.is_ascii_digit())
    })
}

pub fn linked_pr<'a>(item: &Item, prs: &'a [OpenPr]) -> Option<&'a OpenPr> {
    prs.iter().find(|pr| {
        let closes_it = match &item.content {
            Content::Issue { repo, number, .. } => pr.closes.contains(&(repo.clone(), *number)),
            Content::PullRequest { repo, number, .. } => pr.repo == *repo && pr.number == *number,
            Content::Draft { .. } | Content::Hidden => false,
        };
        let mentions_it = item.short_id.as_ref().is_some_and(|id| pr.mentions(id));
        closes_it || mentions_it
    })
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Signal {
    InStep,
    Advance(Status),
    Drift(String),
}

/// Automation only moves an item forward from the status the flow expects; anything else is
/// reported as drift and left as the board has it (N6).
pub fn signal(item: &Item, pr: Option<&OpenPr>) -> Signal {
    let board_says = item.status();
    match pr {
        Some(pr) => {
            let evidence = pr.status();
            match board_says {
                Some(status) if status == evidence => Signal::InStep,
                Some(Status::Started) => Signal::Advance(evidence),
                Some(Status::Finished) if evidence == Status::Delivered => Signal::Advance(evidence),
                Some(status) => Signal::Drift(format!("board says {status}, {}", pr.summary())),
                None => Signal::Drift(format!("no status, {}", pr.summary())),
            }
        }
        None => match (&item.content, board_says) {
            (Content::Issue { closed: true, .. }, Some(status)) if status != Status::Done => {
                Signal::Drift(format!("issue is closed, board says {status}"))
            }
            _ => Signal::InStep,
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn item(status: &str, content: Content) -> Item {
        Item {
            id: "PVTI_1".to_owned(),
            title: "Kata timer".to_owned(),
            status_option: Some(status.to_owned()),
            short_id: Some("KNT-12".parse().unwrap()),
            area: None,
            kind: None,
            content,
        }
    }

    fn issue(number: u32) -> Content {
        Content::Issue {
            node_id: "I_1".to_owned(),
            repo: "me/knotty".to_owned(),
            number,
            closed: false,
            labels: vec![],
        }
    }

    fn pr(closes: Option<u32>, body: &str) -> OpenPr {
        OpenPr {
            repo: "me/knotty".to_owned(),
            number: 40,
            title: "feat: timer".to_owned(),
            body: body.to_owned(),
            author: "agent-bot".to_owned(),
            is_draft: false,
            reviewers: vec![],
            unresolved_threads: 0,
            checks: Some("SUCCESS".to_owned()),
            closes: closes.map(|n| ("me/knotty".to_owned(), n)).into_iter().collect(),
        }
    }

    #[test]
    fn a_pr_that_closes_the_issue_links_to_it() {
        let prs = [pr(Some(7), "")];
        assert!(linked_pr(&item("Started", issue(7)), &prs).is_some());
    }

    #[test]
    fn a_draft_links_through_its_short_id_mention() {
        let draft = item("Started", Content::Draft { draft_id: "DI_1".to_owned() });
        let prs = [pr(None, "Implements KNT-12.")];
        assert!(linked_pr(&draft, &prs).is_some());
    }

    #[test]
    fn a_longer_id_is_not_a_mention() {
        let id: ShortId = "KNT-1".parse().unwrap();
        assert!(!pr(None, "Implements KNT-12 and XKNT-1.").mentions(&id));
        assert!(pr(None, "Implements KNT-1.").mentions(&id));
    }

    #[test]
    fn started_with_an_open_pr_advances_to_finished() {
        let open = pr(Some(7), "");
        assert_eq!(signal(&item("Started", issue(7)), Some(&open)), Signal::Advance(Status::Finished));
    }

    #[test]
    fn a_review_by_someone_else_with_no_open_threads_is_delivered() {
        let mut reviewed = pr(Some(7), "");
        reviewed.reviewers = vec!["reviewer-bot".to_owned()];
        assert_eq!(reviewed.status(), Status::Delivered);
        reviewed.unresolved_threads = 1;
        assert_eq!(reviewed.status(), Status::Finished);
    }

    #[test]
    fn an_icebox_item_with_a_pr_is_drift_not_a_move() {
        let open = pr(Some(7), "");
        assert!(matches!(signal(&item("Icebox", issue(7)), Some(&open)), Signal::Drift(_)));
    }

    #[test]
    fn a_closed_issue_the_board_still_shows_as_started_is_drift() {
        let closed = Content::Issue {
            node_id: "I_1".to_owned(),
            repo: "me/knotty".to_owned(),
            number: 7,
            closed: true,
            labels: vec![],
        };
        assert!(matches!(signal(&item("In progress", closed), None), Signal::Drift(_)));
    }
}

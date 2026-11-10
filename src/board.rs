use anyhow::{Context, Result, bail};
use std::fmt;
use std::str::FromStr;

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Status {
    Icebox,
    Ready,
    Started,
    Finished,
    Delivered,
    Done,
}

impl Status {
    pub const ALL: [Status; 6] = [
        Status::Icebox,
        Status::Ready,
        Status::Started,
        Status::Finished,
        Status::Delivered,
        Status::Done,
    ];

    pub fn name(self) -> &'static str {
        match self {
            Status::Icebox => "Icebox",
            Status::Ready => "Ready",
            Status::Started => "Started",
            Status::Finished => "Finished",
            Status::Delivered => "Delivered",
            Status::Done => "Done",
        }
    }

    /// Also reads the option names boards used before adoption, so unadopted boards still show.
    pub fn from_option_name(name: &str) -> Option<Status> {
        match name.trim().to_lowercase().as_str() {
            "icebox" | "draft" | "researching" | "todo" => Some(Status::Icebox),
            "ready" => Some(Status::Ready),
            "started" | "in progress" | "blocked" => Some(Status::Started),
            "finished" => Some(Status::Finished),
            "delivered" => Some(Status::Delivered),
            "done" => Some(Status::Done),
            _ => None,
        }
    }

    pub fn panel(self) -> Panel {
        match self {
            Status::Icebox => Panel::Icebox,
            Status::Ready => Panel::Backlog,
            Status::Started | Status::Finished | Status::Delivered => Panel::InFlight,
            Status::Done => Panel::Done,
        }
    }
}

impl fmt::Display for Status {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.name())
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Panel {
    Icebox,
    Backlog,
    InFlight,
    Done,
}

impl Panel {
    pub const ALL: [Panel; 4] = [Panel::Icebox, Panel::Backlog, Panel::InFlight, Panel::Done];

    pub fn name(self) -> &'static str {
        match self {
            Panel::Icebox => "ICEBOX",
            Panel::Backlog => "BACKLOG",
            Panel::InFlight => "IN FLIGHT",
            Panel::Done => "DONE",
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct ShortId {
    pub prefix: String,
    pub number: u32,
}

impl FromStr for ShortId {
    type Err = anyhow::Error;

    fn from_str(text: &str) -> Result<Self> {
        let (prefix, number) = text
            .trim()
            .split_once('-')
            .with_context(|| format!("{text:?} is not a short ID like KNT-12"))?;
        if prefix.is_empty() || !prefix.chars().all(|c| c.is_ascii_uppercase()) {
            bail!("{text:?}: the prefix must be uppercase letters, like KNT");
        }
        let number = number
            .parse()
            .with_context(|| format!("{text:?}: the part after '-' must be a number"))?;
        Ok(ShortId { prefix: prefix.to_owned(), number })
    }
}

impl fmt::Display for ShortId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}-{}", self.prefix, self.number)
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Content {
    Draft { draft_id: String },
    Issue { node_id: String, repo: String, number: u32, closed: bool, labels: Vec<String> },
    PullRequest { repo: String, number: u32, closed: bool },
    Hidden,
}

#[derive(Debug, Clone)]
pub struct Item {
    pub id: String,
    pub title: String,
    pub status_option: Option<String>,
    pub short_id: Option<ShortId>,
    pub area: Option<String>,
    pub kind: Option<String>,
    pub content: Content,
}

impl Item {
    pub fn status(&self) -> Option<Status> {
        self.status_option.as_deref().and_then(Status::from_option_name)
    }

    pub fn is_security(&self) -> bool {
        let named_security = |value: &Option<String>| {
            value.as_deref().is_some_and(|v| v.eq_ignore_ascii_case("security"))
        };
        let labeled_security = match &self.content {
            Content::Issue { labels, .. } => labels.iter().any(|l| l.eq_ignore_ascii_case("security")),
            _ => false,
        };
        named_security(&self.area) || named_security(&self.kind) || labeled_security
    }

    pub fn label(&self) -> String {
        if let Some(id) = &self.short_id {
            return id.to_string();
        }
        match &self.content {
            Content::Issue { repo, number, .. } | Content::PullRequest { repo, number, .. } => {
                let name = repo.rsplit('/').next().unwrap_or(repo);
                format!("{name}#{number}")
            }
            Content::Draft { .. } => "draft".to_owned(),
            Content::Hidden => "hidden".to_owned(),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Settings {
    pub prefix: String,
}

impl Settings {
    const MARKER: &'static str = "unpivotal:";

    pub fn from_readme(readme: &str) -> Option<Settings> {
        let line = readme.lines().find(|l| l.trim_start().starts_with(Self::MARKER))?;
        let prefix = line
            .split_whitespace()
            .find_map(|pair| pair.strip_prefix("prefix="))?;
        Some(Settings { prefix: prefix.to_owned() })
    }

    pub fn readme_line(&self) -> String {
        format!("{} prefix={}", Self::MARKER, self.prefix)
    }
}

#[derive(Debug, Clone)]
pub struct Board {
    pub id: String,
    pub number: u32,
    pub title: String,
    pub readme: String,
    pub settings: Option<Settings>,
    pub repos: Vec<String>,
    pub items: Vec<Item>,
}

impl Board {
    pub fn find(&self, id: &ShortId) -> Option<&Item> {
        self.items.iter().find(|item| item.short_id.as_ref() == Some(id))
    }

    pub fn items_in(&self, panel: Panel) -> Vec<&Item> {
        self.items
            .iter()
            .filter(|item| item.status().map(Status::panel) == Some(panel))
            .collect()
    }

    pub fn fuel(&self) -> usize {
        self.items.iter().filter(|item| item.status() == Some(Status::Ready)).count()
    }

    pub fn highest_short_id(&self) -> u32 {
        self.items
            .iter()
            .filter_map(|item| item.short_id.as_ref())
            .map(|id| id.number)
            .max()
            .unwrap_or(0)
    }

    pub fn matches(&self, query: &str) -> bool {
        self.title.eq_ignore_ascii_case(query) || self.number.to_string() == query
    }
}

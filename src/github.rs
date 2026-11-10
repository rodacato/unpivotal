use anyhow::{Context, Result, bail};
use serde::Deserialize;
use serde::de::{DeserializeOwned, IgnoredAny};
use serde_json::{Value, json};
use std::process::Stdio;
use tokio::io::AsyncWriteExt;
use tokio::process::Command;

/// Talks to GitHub through `gh api graphql`, so this program never reads or holds a token.
#[derive(Clone, Copy, Default)]
pub struct GitHub;

#[derive(Deserialize)]
struct Response<T> {
    data: Option<T>,
    errors: Option<Value>,
}

impl GitHub {
    pub async fn query<T: DeserializeOwned>(&self, query: &str, variables: Value) -> Result<T> {
        let stdout = run_gh_graphql(query, variables).await?;
        let response: Response<T> =
            serde_json::from_slice(&stdout).context("decoding GitHub's response")?;
        if let Some(errors) = response.errors {
            bail!("GitHub returned errors: {errors}");
        }
        response.data.context("GitHub returned no data")
    }

    pub async fn mutate(&self, mutation: &str, variables: Value) -> Result<()> {
        self.query::<IgnoredAny>(mutation, variables).await?;
        Ok(())
    }
}

async fn run_gh_graphql(query: &str, variables: Value) -> Result<Vec<u8>> {
    let body = serde_json::to_vec(&json!({ "query": query, "variables": variables }))?;
    let mut child = Command::new("gh")
        .args(["api", "graphql", "--input", "-"])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .context("running `gh api graphql`; is the GitHub CLI installed and logged in?")?;
    child
        .stdin
        .take()
        .context("gh has no stdin")?
        .write_all(&body)
        .await?;

    let output = child.wait_with_output().await?;
    if !output.status.success() && output.stdout.is_empty() {
        bail!(
            "gh api graphql failed: {}",
            String::from_utf8_lossy(&output.stderr).trim()
        );
    }
    Ok(output.stdout)
}

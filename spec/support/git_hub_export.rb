# Writes what `gh project item-list --format json` would, with invented items.
module GitHubExport
  def github_item(title, status: "Draft", content: {}, **fields)
    { id: "PVTI_x", title:, status:, content: { type: "DraftIssue", title:, body: "" }.merge(content) }.merge(fields)
  end

  def github_board(*items, total: items.size)
    JSON.generate(items:, totalCount: total)
  end
end

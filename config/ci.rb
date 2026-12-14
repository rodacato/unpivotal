# Run using bin/ci

CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Style: Ruby", "bin/rubocop"
  step "Style: Shell", "shellcheck bin/backup bin/backup-drill bin/check-private-words bin/check-image bin/move-data bin/move-data-drill bin/docker-entrypoint .devcontainer/*.sh"

  step "Security: Gem audit", "bin/bundler-audit"
  step "Security: Importmap audit", "bin/importmap audit"
  step "Security: Brakeman", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"

  step "Tests", "bundle exec rspec"
  step "Always true: domain without Rails", "bin/check-domain"
  step "Always true: no private words", "bin/check-private-words --self-test"
  step "Always true: backups restore", "bin/backup-drill"
  step "Moving to another installation", "bin/move-data-drill"
end

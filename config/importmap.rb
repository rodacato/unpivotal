# Pin npm packages by running ./bin/importmap

pin "application"
pin "busy"
pin "drafts"
pin "failed_saves"
pin "keyboard"
pin "notice"
pin "saving"
pin "texts"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"

# Nothing leaves the app: every source is the app itself.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src     :none
    policy.script_src      :self
    policy.style_src       :self
    policy.font_src        :self
    policy.img_src         :self
    policy.connect_src     :self
    policy.form_action     :self
    policy.base_uri        :none
    policy.frame_ancestors :none
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src style-src]
end

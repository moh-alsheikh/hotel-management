# frozen_string_literal: true

Devise.setup do |config|
  # ==> Mailer Configuration
  # Configure the e-mail address which will be shown in Devise::Mailer.
  config.mailer_sender = 'no-reply@hotelmanagement.com'

  # Configure the class responsible to send e-mails.
  # config.mailer = 'Devise::Mailer'

  # Configure the parent class responsible to send e-mails.
  # config.parent_mailer = 'ActionMailer::Base'

  # ==> ORM configuration
  require 'devise/orm/active_record'

  # ==> Configuration for any authentication mechanism
  # Configure which keys are used when authenticating a user. The default is
  # just :email. You can configure it to use [:username, :email].
  config.authentication_keys = [:email]

  # Configure parameters from the request object used for authentication.
  # Each entry given should be a request method and it will automatically be
  # taken from the request object directly.
  # How those parameters are used is up to strategies, which twelve information
  # from params as well.
  # config.request_keys = []

  # By default, Devise will store the user in session. You can set that behavior
  # to store in cookies instead by setting the rememberable option below.
  # config.skip_session_storage = [:http_auth]

  # By default, Devise will store the user in session. You can set that behavior
  # to store in cookies instead by setting the rememberable option below.
  config.skip_session_storage = [:http_auth]

  # ==> Configuration for :database_authenticatable
  # For bcrypt, this is the cost for hashing the password and defaults to 12.
  # If using other encryption, it sets how many times you want the encryption
  # to be applied.
  config.stretches = Rails.env.test? ? 1 : 12

  # Set up a pepper to generate the encrypted password.
  # config.pepper = 'your-secret-pepper-string'

  # Send a notification to the original email when the user's email is changed.
  config.send_email_changed_notification = true

  # Send a notification email when the user's password is changed.
  config.send_password_change_notification = true

  # ==> Configuration for :confirmable
  # A period that the user is allowed to access the website even without
  # confirming his account. For instance, if set to 2.days, the user will be
  # able to access the website for two days without confirming it. When this
  # period expires, the user will no longer be able to sign in without
  # confirming their account.
  # config.allow_unconfirmed_access_for = 2.days

  # A period that the user is allowed to confirm their account before their
  # token becomes invalid. For example, if set to 3.days, the user can confirm
  # their account within 3 days after the mail was sent, but on the 4th day
  # this token is no longer valid and a new one is needed.
  # config.confirm_within = 3.days

  # If true, uses the confirmation token as a unique identifier for the user.
  # config.skip_confirmation_for_oauth_authorized_users = true

  # ==> Configuration for :rememberable
  # The time the user will be remembered without asking for credentials again.
  # config.remember_for = 2.weeks

  # Invalidates all the remember me tokens when the user signs out.
  config.expire_all_remember_me_on_sign_out = true

  # ==> Configuration for :validatable
  # Range for password length.
  config.password_length = 8..128

  # Email regex used to validate email formats.
  config.email_regexp = /\A[^@\s]+@[^@\s]+\z/

  # ==> Configuration for :timeoutable
  # Session timeout — 8 hours for hotel staff shifts
  config.timeout_in = 8.hours

  # ==> Configuration for :lockable
  # Defines which strategy will be used to lock an account.
  # :failed_attempts  => Locks an account after a number of failed attempts to sign in.
  # :none             => No lock strategy.
  config.lock_strategy = :failed_attempts

  # Defines which key will be used when locking and unlocking an account.
  config.unlock_keys = [:email]

  # Defines which strategy will be used to unlock an account.
  # :email => Sends an unlock link to the user email
  # :time  => Re-enables login after a certain amount of time (see :unlock_in below)
  # :both  => Enables both strategies
  # :none  => No unlock strategy.
  config.unlock_strategy = :both

  # Number of authentication tries before locking an account if lock_strategy is
  # :failed_attempts.
  config.maximum_attempts = 5

  # Time interval to unlock the account if :time is enabled as unlock_strategy.
  config.unlock_in = 1.hour

  # Warn the user when their account is locked.
  config.last_attempt_warning = true

  # ==> Configuration for :recoverable
  # Defines the time period within which the password must be reset or the
  # token expires.
  config.reset_password_within = 6.hours

  # When set to false, does not sign a user in automatically after their password is
  # reset. Defaults to true, so a user is signed in automatically after a reset.
  config.sign_in_after_reset_password = true

  # ==> Configuration for :encryptable
  # Allow you to use another encryption algorithm besides bcrypt (default).
  # config.encryptor = :sha512

  # ==> Scopes configuration
  # Turn scoped views on. Before rendering "sessions/new", it will first check for
  # "users/sessions/new". It's turned off by default because it's slower if you
  # are using only default views.
  config.scoped_views = false

  # Configure the default scope given to Warden.
  config.default_scope = :user

  # Set this configuration to false if you want /users/sign_out to sign out
  # only the current scope. Setting it true signs out all scopes.
  config.sign_out_all_scopes = true

  # ==> Navigation configuration
  # Lists the formats that should be treated as navigational.
  config.navigational_formats = ['*/*', :html, :turbo_stream]

  # The default HTTP method used to sign out a resource.
  config.sign_out_via = :delete

  # ==> OmniAuth
  # Add a new OmniAuth provider. Check the wiki for more information on setting
  # up on your models and hooks.
  # config.omniauth :github, 'APP_ID', 'APP_SECRET', scope: 'user,public_repo'

  # ==> Warden configuration
  # If you want to use other strategies, that are not supported by some
  # Warden.strategies.add :custom_strategy do
  # ...
  # end
  # config.warden do |manager|
  #   manager.intercept_401 = false
  #   manager.default_strategies(scope: :user).unshift :some_external_strategy
  # end

  # ==> Mountable engine configurations
  # When using Devise inside an engine, let's call it `MyEngine`, and this engine
  # is mountable, there are some extra configurations to be taken into account.
  # The following options are available, assuming the engine is mounted at the root
  # level.

  # Make Devise use your own router helpers as opposed to calling `main_app`.
  # config.router_name = :my_engine

  # By default, devise will store the user in session. You can set that behavior
  # to store in cookies instead by setting the rememberable option below.
  # config.rememberable_options = {}

  # config.parent_controller = 'DeviseController'
end

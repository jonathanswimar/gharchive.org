# Integration snippet: demonstrate how to use the GitHubAppAuth helper in crawler.rb
# Adjust the require path as needed for your project layout.
require_relative 'github_app_auth' # -> crawler/github_app_auth.rb

# Initialize from env (or other config source)
app_id = ENV.fetch('GITHUB_APP_ID')
private_key = ENV['GITHUB_PRIVATE_KEY'] # optional: PEM text
private_key_path = ENV['GITHUB_PRIVATE_KEY_PATH'] # optional: path to PEM file
installation_id = ENV['GITHUB_APP_INSTALLATION_ID'] # optional
account = ENV['GITHUB_APP_ACCOUNT'] # optional

auth = GitHubAppAuth.new(
  app_id: app_id,
  private_key: private_key,
  private_key_path: private_key_path,
  installation_id: installation_id,
  account: account
)

# When making requests to GitHub's APIs, get the installation token:
installation_token = auth.get_token

# Example: set headers on your request (Net::HTTP shown; adapt for your HTTP client)
# req['Authorization'] = "token #{installation_token}"
# req['Accept'] = 'application/vnd.github.v3+json'
# req['User-Agent'] = ENV['GITHUB_APP_USER_AGENT'] || 'gharchive-crawler'
#
# Replace any previous usage of a static/personal token with auth.get_token (or cached token).
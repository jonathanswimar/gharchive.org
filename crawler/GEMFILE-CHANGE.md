Please add the following line to the repository Gemfile and run `bundle install` to enable JWT signing for GitHub App authentication:

Add to Gemfile:

    gem 'jwt', '~> 2.6'

Rationale:
- The helper `crawler/github_app_auth.rb` uses the `jwt` gem to sign the App JWT (RS256). Adding the gem and bundling will allow the crawler to request installation access tokens.

Also update your crawler to require the helper and call `auth.get_token` when setting the Authorization header for GitHub API requests, replacing any static personal access token.
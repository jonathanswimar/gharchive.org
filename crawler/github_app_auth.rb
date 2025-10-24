#!/usr/bin/env ruby
# crawler/github_app_auth.rb
# Helper to obtain and cache a GitHub App installation access token.
# Usage:
#   auth = GitHubAppAuth.new(
#     app_id: ENV['GITHUB_APP_ID'],
#     private_key: ENV['GITHUB_PRIVATE_KEY'], # optional: PEM text
#     private_key_path: ENV['GITHUB_PRIVATE_KEY_PATH'], # optional: path to PEM file
#     installation_id: ENV['GITHUB_APP_INSTALLATION_ID'], # optional
#     account: ENV['GITHUB_APP_ACCOUNT'] # optional: pick installation by account/login
#   )
#   token = auth.get_token
require 'jwt'
require 'net/http'
require 'json'
require 'openssl'
require 'time'

class GitHubAppAuth
  def initialize(app_id:, private_key: nil, private_key_path: nil, installation_id: nil, account: nil, user_agent: ENV['GITHUB_APP_USER_AGENT'] || 'gharchive-crawler')
    @app_id = app_id.to_s
    @private_key = private_key || (private_key_path && File.read(private_key_path))
    @installation_id = installation_id && installation_id.to_s
    @account = account
    @user_agent = user_agent
    raise ArgumentError, "app_id and private_key or private_key_path are required" unless @app_id && @private_key
    @cached_token = nil
    @token_expires_at = Time.at(0)
  end

  # Build a short-lived JWT for the GitHub App (valid <= 10 minutes)
  def build_jwt
    now = Time.now.to_i
    payload = {
      iat: now - 60,
      exp: now + (10 * 60),
      iss: @app_id
    }
    key = OpenSSL::PKey::RSA.new(@private_key)
    JWT.encode(payload, key, 'RS256')
  end

  # If installation_id wasn't provided, list installations and either
  # pick the one matching @account or the first installation.
  def ensure_installation_id
    return @installation_id if @installation_id
    uri = URI("https://api.github.com/app/installations")
    req = Net::HTTP::Get.new(uri)
    req['Authorization'] = "Bearer #{build_jwt}"
    req['Accept'] = 'application/vnd.github.v3+json'
    req['User-Agent'] = @user_agent

    res = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) {|http| http.request(req) }
    unless res.is_a?(Net::HTTPSuccess)
      raise "Failed to list installations: #{res.code} #{res.body}"
    end

    installs = JSON.parse(res.body)
    if @account && !@account.strip.empty?
      inst = installs.find { |i| i['account'] && i['account']['login'].downcase == @account.downcase }
      raise "Installation for account #{@account} not found among installations" unless inst
      @installation_id = inst['id'].to_s
    else
      raise "No installations found for this app" if installs.empty?
      @installation_id = installs.first['id'].to_s
    end
    @installation_id
  end

  # Returns a valid installation access token, caching until near expiry.
  def get_token
    # refresh if token missing or expiring within 60s
    return @cached_token if @cached_token && Time.now < (@token_expires_at - 60)

    inst_id = ensure_installation_id
    uri = URI("https://api.github.com/app/installations/#{inst_id}/access_tokens")
    req = Net::HTTP::Post.new(uri)
    req['Authorization'] = "Bearer #{build_jwt}"
    req['Accept'] = 'application/vnd.github.v3+json'
    req['User-Agent'] = @user_agent

    res = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) {|http| http.request(req) }
    unless res.is_a?(Net::HTTPSuccess)
      raise "Failed to create installation access token: #{res.code} #{res.body}"
    end

    body = JSON.parse(res.body)
    @cached_token = body['token']
    @token_expires_at = Time.parse(body['expires_at'])
    @cached_token
  end
end

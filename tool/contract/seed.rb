# Creates the invented test data inside the throw-away Sure (issue #23):
# one family, one admin user, one EUR checking account, one category and one
# read_write API key. Run with `bin/rails runner /seed/seed.rb`.
# The LAST line it prints is `KEY=<api key>`; the workflow reads only that.
# Modelled on Sure v0.7.6's own app/models/demo/generator.rb and api_key.rb.

family = Family.create!(
  name: "Contract Test Family",
  currency: "EUR",
  locale: "en",
  country: "DE",
  timezone: "Europe/Berlin",
  date_format: "%Y-%m-%d"
)

user = family.users.create!(
  email: "contract-test@example.invalid",
  first_name: "Contract",
  last_name: "Test",
  role: "admin",
  password: "Contract-Test-1!",
  onboarded_at: Time.current
)

family.accounts.create!(
  accountable: Depository.new(subtype: "checking"),
  name: "Contract Test Account",
  balance: 1000,
  currency: "EUR"
)

unless family.categories.exists?(name: "Contract Food")
  family.categories.create!(name: "Contract Food", color: "#e99537", lucide_icon: "utensils")
end

# A second category, for the split-by-category contract test.
unless family.categories.exists?(name: "Contract Home")
  family.categories.create!(name: "Contract Home", color: "#6471eb", lucide_icon: "house")
end

api_key = user.api_keys.create!(
  name: "contract-test",
  scopes: [ "read_write" ],
  source: "mobile",
  key: ApiKey.generate_secure_key
)

puts "KEY=#{api_key.plain_key}"

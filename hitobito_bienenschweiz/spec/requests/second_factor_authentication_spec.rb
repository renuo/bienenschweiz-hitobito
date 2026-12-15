# frozen_string_literal: true

# Copyright (c) 2012-2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

RSpec.describe "Second factor authentication", type: :request do
  describe "GET /users/second_factor" do
    before { sign_in(people(:admin)) }

    it "recommends Microsoft Authenticator and does not offer to copy the secret" do
      get "/users/second_factor", params: {second_factor: "totp"}

      expect(response).to have_http_status(:ok)
      link = Capybara.string(response.body).find_link("Microsoft Authenticator")
      expect(link[:href]).to eq("https://support.microsoft.com/de-de/authenticator/download-microsoft-authenticator")
      expect(response.body).to include("Wir empfehlen dir <a")
      expect(response.body).not_to include("freeOTP")
      expect(response.body).not_to include("2FA-Schlüssel direkt kopieren")
    end
  end
end

# frozen_string_literal: true

# Copyright (c) 2012-2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

RSpec.describe "Devise sessions", type: :request do
  describe "GET /users/sign_in" do
    it "names BEECOR on the OAuth login" do
      get "/users/sign_in", params: {oauth: true}

      expect(response.body).to include("Anmelden mit BEECOR")
      expect(response.body).not_to include("Anmelden mit hitobito")
    end
  end
end

# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"

RSpec.describe "Group self registration toggle", type: :request do
  let(:root) { groups(:root) }
  let(:group) { groups(:mitglieder) }

  before do
    group.update!(self_registration_role_type: Group::Mitglieder::AnderesMitglied.sti_name,
      main_self_registration_group: true)
  end

  context "when enabled" do
    it "shows the self registration form and the link on the login page" do
      get group_self_registration_path(group)
      expect(response).to have_http_status(:ok)

      get new_person_session_path
      expect(response.body).to include(group_self_registration_path(group_id: group.id))
    end

    it "allows existing people to inscribe themselves" do
      sign_in(Fabricate(:person))
      get group_self_inscription_path(group)
      expect(response).to have_http_status(:ok)
    end
  end

  context "when disabled" do
    before { root.update!(group_self_registration_disabled: true) }

    it "redirects away from the self registration form" do
      get group_self_registration_path(group)
      expect(response).to redirect_to(group_path(group))
    end

    it "hides the link on the login page" do
      get new_person_session_path
      expect(response.body).not_to include(group_self_registration_path(group_id: group.id))
    end

    it "does not allow existing people to inscribe themselves" do
      admin = people(:admin)
      sign_in(admin)
      get group_self_inscription_path(group)
      expect(response).to redirect_to(group_person_path(admin.default_group_id, admin))
    end

    it "does not create a person when submitting the self registration form" do
      expect do
        post group_self_registration_path(group), params: {
          wizards_signup_group_wizard: {main_email_field: {email: "new@example.com"}}
        }
      end.not_to change { Person.count }

      expect(response).to redirect_to(group_path(group))
    end
  end

  describe "JSON:API" do
    let(:service_token) do
      Fabricate(:service_token, layer: root, permission: :layer_and_below_read, groups: true)
    end

    def jsonapi_headers
      super.merge("X-TOKEN" => service_token.token)
    end

    def self_registration_url
      jsonapi_get "/api/groups/#{group.id}"
      expect(response).to have_http_status(:ok)
      JSON.parse(response.body).dig("data", "attributes", "self_registration_url")
    end

    it "exposes the self registration url when enabled" do
      expect(self_registration_url).to include(group_self_registration_path(group_id: group.id))
    end

    it "hides the self registration url when disabled" do
      root.update!(group_self_registration_disabled: true)

      expect(self_registration_url).to be_nil
    end
  end
end

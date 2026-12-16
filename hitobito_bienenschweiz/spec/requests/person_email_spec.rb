# frozen_string_literal: true

# Copyright (c) 2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

RSpec.describe PeopleController, type: :request do
  let(:role) { Fabricate(:siegel_imker_role, sektion: groups(:aarau_und_umgebung)) }
  let(:person) { role.person }
  let(:old_email) { person.email }

  def update_own_person
    patch "/groups/#{role.group_id}/people/#{person.id}",
      params: {person: {email: "changed@example.com", first_name: "Changed"}}
  end

  before do
    old_email
    sign_in(person)
  end

  it "updates other attributes but keeps the email" do
    update_own_person

    expect(response).to redirect_to(group_person_path(role.group_id, person))
    person.reload
    expect(person.first_name).to eq("Changed")
    expect(person.email).to eq(old_email)
    expect(person.unconfirmed_email).to be_nil
  end

  it "shows the email as read-only in the form" do
    get "/groups/#{role.group_id}/people/#{person.id}/edit"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(old_email)
    expect(response.body).not_to include('name="person[email]"')
  end
end

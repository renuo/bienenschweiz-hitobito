# frozen_string_literal: true

#  Copyright (c) 2023, BienenSchweiz. This file is part of
#  hitobito and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito.

require "spec_helper"

RSpec.describe PeopleController, type: :request do
  let(:group) { groups(:root) }
  let(:admin) { people(:admin) }

  before do
    roles(:admin)
    sign_in(admin)
  end

  describe "#show" do
    let(:person) {
      Fabricate(:person, hive_count: "around 8", honey_yield: "a bunch", export_to_website: false,
        num_ad_boards: 66, num_ad_boards_legacy: 77, salutation: "the very magnificent",
        abacus_subject_key: 123456)
    }

    before do
      Fabricate(:role, person:, group:,
        type: Group::Dachverband::AdministratorBienenSchweiz.sti_name)
    end

    it "shows the added fields" do
      get group_person_path(group, person)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(person.last_name)
      expect(response.body).not_to include("around 8")
      expect(response.body).not_to include("a bunch")
      expect(response.body).to include("66")
      expect(response.body).to include(Person.human_attribute_name(:num_ad_boards_legacy))
      expect(response.body).to include("77")
      expect(response.body).to include("the very magnificent")
      expect(response.body).to include("Abacus Kundennummer")
      expect(response.body).to include("123456")
    end

    context "with a role with export_to_website false" do
      before {
        Fabricate(:role, person:, group:,
          type: Group::Dachverband::AdministratorBienenSchweiz.sti_name,
          export_to_website: false)
      }

      it "shows the eye_slash icon in the roles aside" do
        get group_person_path(group, person)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("eye-slash")
      end
    end

    context "without num_ad_boards" do
      let(:person) {
        Fabricate(:person, num_ad_boards: nil, num_ad_boards_legacy: nil)
      }

      it "does not render num_ad_boards" do
        get group_person_path(group, person)
        expect(response).to have_http_status(:ok)
        expect(response.body).not_to include(Person.human_attribute_name(:num_ad_boards))
        expect(response.body).not_to include(Person.human_attribute_name(:num_ad_boards_legacy))
      end
    end
  end

  describe "#edit" do
    it "renders the show_email_on_website checkbox next to the email" do
      get edit_group_person_path(group, admin)
      expect(response).to have_http_status(:ok)
      email_row = Capybara.string(response.body)
        .find_field("person[show_email_on_website]", type: "checkbox").find(:xpath, "../..")
      expect(email_row).to have_text(admin.email)
      expect(email_row).to have_text("Auf Webseite anzeigen")
    end
  end

  describe "#update" do
    let(:person) { Fabricate(:person) }
    let(:person_params) do
      {
        first_name: "Max",
        last_name: "Muster",
        email: "test@example.com",
        hive_count: "7-9",
        honey_yield: "42 Liter",
        export_to_website: false,
        num_ad_boards: 5,
        num_ad_boards_legacy: 3,
        salutation: "Dear Max",
        show_email_on_website: false,
        abacus_subject_key: 4711
      }
    end

    before do
      Fabricate(:role, person:, group:,
        type: Group::Dachverband::AdministratorBienenSchweiz.sti_name)
    end

    it "updates the person with the added fields" do
      expect do
        patch "/groups/#{group.id}/people/#{person.id}", params: {person: person_params}
      end.not_to change { Person.count }

      person.reload
      expect(person).to be_present
      expect(person.hive_count).to eq("7-9")
      expect(person.honey_yield).to eq("42 Liter")
      expect(person.export_to_website).to eq(false)
      expect(person.num_ad_boards).to eq(5)
      expect(person.num_ad_boards_legacy).to eq(3)
      expect(person.salutation).to eq("Dear Max")
      expect(person.show_email_on_website).to eq(false)
      expect(person.abacus_subject_key).to eq(4711)
    end

    it "shows the abacus subject key field in the form" do
      get "/groups/#{group.id}/people/#{person.id}/edit"
      expect(response.body).to include("person[abacus_subject_key]")
    end
  end
end

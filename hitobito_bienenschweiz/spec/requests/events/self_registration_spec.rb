# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"

RSpec.describe "Self registration toggles", type: :request do
  let(:root) { groups(:root) }
  let(:course) { events(:top_course) }

  describe "editing the Dachverband" do
    before { sign_in(people(:admin)) }

    it "shows the toggles in their own tab" do
      get edit_group_path(root)

      expect(response.body).to include("Selbstanmeldung")
      expect(response.body).to include("group[course_self_registration_disabled]")
      expect(response.body).to include("group[event_self_registration_disabled]")
      expect(response.body).to include("group[group_self_registration_disabled]")
    end

    it "saves the toggles" do
      patch group_path(root), params: {group: {course_self_registration_disabled: "1",
                                               group_self_registration_disabled: "1"}}

      root.reload
      expect(root.course_self_registration_disabled).to be true
      expect(root.event_self_registration_disabled).to be false
      expect(root.group_self_registration_disabled).to be true
    end
  end

  describe "public event page" do
    let(:page) { Capybara.string(response.body) }

    it "shows the login and registration forms when applications are possible" do
      get group_public_event_path(root, course)

      expect(page).to have_css("h1", text: course.to_s)
      expect(page).to have_css("form[action='#{register_group_event_path(root, course)}']")
      expect(page).to have_css("form[action='#{person_session_path}']")
    end

    it "only shows the details when course self registration is disabled" do
      root.update!(course_self_registration_disabled: true)

      get group_public_event_path(root, course)

      expect(response).to have_http_status(:ok)
      expect(page).to have_css("h1", text: course.to_s)
      expect(page).to have_no_css("form[action='#{register_group_event_path(root, course)}']")
      expect(page).to have_no_css("form[action='#{person_session_path}']")
    end

    it "refuses external registration when course self registration is disabled" do
      root.update!(course_self_registration_disabled: true)

      get register_group_event_path(root, course)

      expect(response).to redirect_to(new_person_session_path)
    end
  end

  describe "applying as a logged in person" do
    let(:person) { people(:admin) }
    let(:contact_data_path) do
      contact_data_group_event_participations_path(root, course,
        event_role: {type: Event::Course::Role::Participant.sti_name})
    end

    before { sign_in(person) }

    it "shows the apply button when applications are possible" do
      get group_event_path(root, course)

      expect(response.body).to include(contact_data_group_event_participations_path(root, course))
    end

    it "hides the apply button when course self registration is disabled" do
      root.update!(course_self_registration_disabled: true)

      get group_event_path(root, course)

      expect(response).to have_http_status(:ok)
      expect(response.body)
        .not_to include(contact_data_group_event_participations_path(root, course))
    end

    it "refuses the application form when course self registration is disabled" do
      root.update!(course_self_registration_disabled: true)

      get contact_data_path

      expect(response).to redirect_to(group_event_path(root, course))
      expect(flash[:alert]).to be_present
    end

    it "does not affect courses when only event self registration is disabled" do
      root.update!(event_self_registration_disabled: true)

      get contact_data_path

      expect(response).to have_http_status(:ok)
    end
  end
end

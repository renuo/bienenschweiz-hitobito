# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"

describe Bienenschweiz::Event::SelfRegistration do
  let(:event) { events(:top_event) }
  let(:course) { events(:top_course) }
  let(:person) { Fabricate(:person) }

  # The toggles are memoized per request; untyped specs don't reset CurrentAttributes.
  after { Bienenschweiz::SelfRegistration.reset }

  def disable(attr)
    groups(:root).update!(attr => true)
    Bienenschweiz::SelfRegistration.reset
  end

  def can_apply?(event)
    participation = Event::Participation.new(event: event, participant: person)
    Ability.new(person).can?(:create, participation)
  end

  context "when nothing is disabled" do
    it "allows applications for events and courses" do
      expect(event).to be_application_possible
      expect(course).to be_application_possible
      expect(Event.application_possible).to include(event, course)
      expect(can_apply?(course)).to be true
    end
  end

  context "when self registration for courses is disabled" do
    before { disable(:course_self_registration_disabled) }

    it "blocks courses only" do
      expect(course).not_to be_application_possible
      expect(event).to be_application_possible
    end

    it "excludes courses from the application_possible scope" do
      expect(Event.application_possible).to include(event)
      expect(Event.application_possible).not_to include(course)
      expect(Event::Course.application_possible).to be_empty
    end

    it "denies creating an own participation" do
      expect(can_apply?(course)).to be false
    end
  end

  context "when self registration for events is disabled" do
    before { disable(:event_self_registration_disabled) }

    it "blocks events only" do
      expect(event).not_to be_application_possible
      expect(course).to be_application_possible
    end

    it "excludes events from the application_possible scope" do
      expect(Event.application_possible).to include(course)
      expect(Event.application_possible).not_to include(event)
      expect(Event::Course.application_possible).to include(course)
    end
  end
end

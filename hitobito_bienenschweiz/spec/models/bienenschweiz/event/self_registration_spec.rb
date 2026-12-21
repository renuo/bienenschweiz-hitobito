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

    it "denies creating an own participation for events but not for courses" do
      expect(can_apply?(event)).to be false
      expect(can_apply?(course)).to be true
    end
  end

  context "when self registration for events and courses is disabled" do
    before do
      groups(:root).update!(event_self_registration_disabled: true,
        course_self_registration_disabled: true)
      Bienenschweiz::SelfRegistration.reset
    end

    it "blocks both" do
      expect(event).not_to be_application_possible
      expect(course).not_to be_application_possible
    end

    it "returns an empty application_possible scope" do
      expect(Event.application_possible).to be_empty
    end
  end

  context "when the event itself is not open for applications" do
    before { course.update!(application_opening_at: 1.week.from_now) }

    it "keeps the core restrictions" do
      expect(course).not_to be_application_possible
      expect(Event.application_possible).not_to include(course)
    end
  end
end

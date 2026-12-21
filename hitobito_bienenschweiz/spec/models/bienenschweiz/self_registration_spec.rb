# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"

describe Bienenschweiz::SelfRegistration do
  let(:root) { groups(:root) }

  # The toggles are memoized per request; untyped specs don't reset CurrentAttributes.
  before { described_class.reset }
  after { described_class.reset }

  it "has everything enabled by default" do
    expect(described_class.events_disabled?).to be false
    expect(described_class.courses_disabled?).to be false
    expect(described_class.groups_disabled?).to be false
  end

  it "reads each toggle from the Dachverband" do
    root.update!(event_self_registration_disabled: true, group_self_registration_disabled: true)

    expect(described_class.events_disabled?).to be true
    expect(described_class.courses_disabled?).to be false
    expect(described_class.groups_disabled?).to be true
  end

  it "has everything enabled when there is no Dachverband" do
    allow(Group::Dachverband).to receive(:first).and_return(nil)

    expect(described_class.events_disabled?).to be false
    expect(described_class.courses_disabled?).to be false
    expect(described_class.groups_disabled?).to be false
  end

  it "loads the settings only once until reset" do
    expect(described_class.courses_disabled?).to be false

    root.update!(course_self_registration_disabled: true)
    expect(Group::Dachverband).not_to receive(:first)
    expect(described_class.courses_disabled?).to be false
  end

  it "picks up changes after a reset" do
    expect(described_class.courses_disabled?).to be false

    root.update!(course_self_registration_disabled: true)
    described_class.reset

    expect(described_class.courses_disabled?).to be true
  end

  describe ".disabled_for?" do
    let(:event) { events(:top_event) }
    let(:course) { events(:top_course) }

    it "uses the course toggle for courses" do
      root.update!(course_self_registration_disabled: true)

      expect(described_class.disabled_for?(course)).to be true
      expect(described_class.disabled_for?(event)).to be false
    end

    it "uses the event toggle for other events" do
      root.update!(event_self_registration_disabled: true)

      expect(described_class.disabled_for?(event)).to be true
      expect(described_class.disabled_for?(course)).to be false
    end
  end
end

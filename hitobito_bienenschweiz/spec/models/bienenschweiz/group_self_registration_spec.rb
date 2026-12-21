# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"

describe Bienenschweiz::GroupSelfRegistration do
  let(:group) { groups(:mitglieder) }

  # The toggles are memoized per request; untyped specs don't reset CurrentAttributes.
  after { Bienenschweiz::SelfRegistration.reset }

  before do
    group.update!(self_registration_role_type: Group::Mitglieder::AnderesMitglied.sti_name)
  end

  it "is active when not disabled" do
    expect(group).to be_self_registration_active
    expect(Group.self_registration_active).to include(group)
  end

  it "is inactive when disabled on the Dachverband" do
    groups(:root).update!(group_self_registration_disabled: true)
    Bienenschweiz::SelfRegistration.reset

    expect(group).not_to be_self_registration_active
    expect(Group.self_registration_active).to be_empty
    expect(group.reload.self_registration_role_type).to be_present
  end

  it "stays inactive for groups without self registration when enabled" do
    other = groups(:root)

    expect(other).not_to be_self_registration_active
    expect(Group.self_registration_active).not_to include(other)
  end

  it "is active again after re-enabling" do
    groups(:root).update!(group_self_registration_disabled: true)
    Bienenschweiz::SelfRegistration.reset
    expect(group).not_to be_self_registration_active

    groups(:root).update!(group_self_registration_disabled: false)
    Bienenschweiz::SelfRegistration.reset
    expect(group).to be_self_registration_active
  end
end

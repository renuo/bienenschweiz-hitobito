# frozen_string_literal: true

# Copyright (c) 2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

describe "Group::ThemenbezogeneKontakte::WeiterePersonen" do
  let(:role) do
    Fabricate(Group::ThemenbezogeneKontakte::WeiterePersonen.sti_name.to_sym,
      group: groups(:themenbezogene_kontakte))
  end
  let(:person) { role.person.reload }

  it "lets an administrator update the person" do
    expect(Ability.new(people(:admin))).to be_able_to(:update, person)
  end

  it "grants no permissions" do
    ability = Ability.new(person)

    expect(ability).not_to be_able_to(:show, people(:member))
    expect(ability).not_to be_able_to(:update, groups(:themenbezogene_kontakte))
  end
end

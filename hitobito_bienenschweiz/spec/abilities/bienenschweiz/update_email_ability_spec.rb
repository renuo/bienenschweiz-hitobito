# frozen_string_literal: true

# Copyright (c) 2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

describe "update_email ability" do
  subject(:ability) { Ability.new(user) }

  let(:user) { Fabricate(:person) }
  let(:sektion) { groups(:aarau_und_umgebung) }
  let(:beekeeper) { Fabricate(:siegel_imker_role, sektion:).person }

  context "as Group::Dachverband::AdministratorBienenSchweiz" do
    before do
      Fabricate(Group::Dachverband::AdministratorBienenSchweiz.sti_name.to_sym,
        group: groups(:root), person: user)
    end

    it "may update people but not their email" do
      expect(ability).to be_able_to(:update, beekeeper)
      expect(ability).not_to be_able_to(:update_email, beekeeper)
      expect(ability).not_to be_able_to(:update_email, user)
    end
  end

  context "as Group::SektionAdministrator::AdminSektion" do
    before do
      Fabricate(Group::SektionAdministrator::AdminSektion.sti_name.to_sym,
        group: groups(:sektion_admin_381), person: user)
    end

    it "may update people in the layer but not their email" do
      expect(ability).to be_able_to(:update, beekeeper)
      expect(ability).not_to be_able_to(:update_email, beekeeper)
    end

    it "may not update her own email" do
      expect(ability).to be_able_to(:update, user)
      expect(ability).not_to be_able_to(:update_email, user)
    end
  end

  context "as beekeeper" do
    let(:user) { beekeeper }

    it "may update herself but not her email" do
      expect(ability).to be_able_to(:update, user)
      expect(ability).not_to be_able_to(:update_email, user)
    end
  end

  context "as manager" do
    let(:managed) { Fabricate(:person) }

    before { user.manageds << managed }

    it "may not update the email of a managed person" do
      expect(ability).not_to be_able_to(:update_email, managed)
    end
  end

  context "as root" do
    let(:user) { Fabricate(:person, email: Settings.root_email) }

    it "may update the email of others" do
      expect(ability).to be_able_to(:update_email, beekeeper)
    end
  end
end

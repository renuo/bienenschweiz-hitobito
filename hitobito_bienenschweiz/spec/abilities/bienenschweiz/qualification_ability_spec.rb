# frozen_string_literal: true

# Copyright (c) 2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

describe Bienenschweiz::QualificationAbility do
  subject(:ability) { Ability.new(user.reload) }

  let(:kantonalverband) { groups(:aargauer_kantonalverband) }
  let(:kantonalverband_admin_group) do
    Group::KantonalverbandAdministrator.create!(name: "Admin", parent: kantonalverband)
  end
  let(:sektion_admin_group) { groups(:sektion_admin_381) }

  let(:target) do
    Fabricate(Group::SektionAdministrator::ErfassungVeranstaltungen.sti_name.to_sym,
      group: sektion_admin_group).person
  end
  let(:qualification) do
    Qualification.new(person: target, qualification_kind: qualification_kinds(:siegelimker),
      start_at: Time.zone.today)
  end

  def fabricate_user(role_class, group)
    Fabricate(role_class.sti_name.to_sym, group: group).person
  end

  shared_examples "may not manage qualifications" do
    it "may not create or destroy qualifications" do
      expect(ability).not_to be_able_to(:create, qualification)
      expect(ability).not_to be_able_to(:destroy, qualification)
    end
  end

  context "Administrator BienenSchweiz" do
    let(:user) { people(:admin) }

    it "may create and destroy qualifications" do
      expect(ability).to be_able_to(:create, qualification)
      expect(ability).to be_able_to(:destroy, qualification)
    end
  end

  context "Admin Sektion" do
    let(:user) { fabricate_user(Group::SektionAdministrator::AdminSektion, sektion_admin_group) }

    it_behaves_like "may not manage qualifications"
  end

  context "Kontakte (Sektion)" do
    let(:user) { fabricate_user(Group::SektionAdministrator::Kontakte, sektion_admin_group) }

    it_behaves_like "may not manage qualifications"
  end

  context "Admin Kanton" do
    # layer_full only reaches people in the kantonalverband layer itself
    let(:target) do
      fabricate_user(Group::KantonalverbandAdministrator::Kontakte, kantonalverband_admin_group)
    end
    let(:user) do
      fabricate_user(Group::KantonalverbandAdministrator::AdminKanton, kantonalverband_admin_group)
    end

    it_behaves_like "may not manage qualifications"
  end

  context "Kontakte (Kantonalverband)" do
    let(:target) do
      fabricate_user(Group::KantonalverbandAdministrator::AdminKanton, kantonalverband_admin_group)
    end
    let(:user) do
      fabricate_user(Group::KantonalverbandAdministrator::Kontakte, kantonalverband_admin_group)
    end

    it_behaves_like "may not manage qualifications"
  end
end

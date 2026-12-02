# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"

describe Role, "required qualification" do
  let(:person) { Fabricate(:person) }
  let(:sektion) { groups(:aarau_und_umgebung) }
  let(:fachpersonen) { groups(:fachpersonen_380) }
  let(:siegelimker) { Fabricate(:group, type: Group::Siegelimker.sti_name, parent: sektion) }

  def build_role(type, group)
    Role.new(type: type.sti_name, group:, person:, start_on: Time.zone.today)
  end

  {
    Group::Fachpersonen::FachpersonBildung => :fachperson_bildung,
    Group::Fachpersonen::FachpersonProdukte => :fachperson_produkte,
    Group::Fachpersonen::FachpersonZuchtVermehrung => :fachperson_zucht,
    Group::Siegelimker::Siegelimker => :siegelimker
  }.each do |type, kind_key|
    context type.name.demodulize do
      let(:group) { (type.module_parent == Group::Siegelimker) ? siegelimker : fachpersonen }
      let(:kind) { qualification_kinds(kind_key) }

      subject(:role) { build_role(type, group) }

      it "is invalid without the qualification" do
        expect(role).not_to be_valid
        expect(role.errors[:base].join).to include(kind.label)
      end

      it "is valid with an active qualification" do
        person.qualifications.create!(qualification_kind: kind, start_at: 1.year.ago)
        expect(role).to be_valid
      end

      it "is invalid with a qualification of another kind" do
        other_key = (kind_key == :siegelimker) ? :fachperson_bildung : :siegelimker
        other_kind = qualification_kinds(other_key)
        person.qualifications.create!(qualification_kind: other_kind, start_at: 1.year.ago)
        expect(role).not_to be_valid
      end

      it "does not grant the role when the qualification is added" do
        expect do
          person.qualifications.create!(qualification_kind: kind, start_at: 1.year.ago)
        end.not_to change { person.roles.count }
      end
    end
  end

  it "is invalid with an expired qualification" do
    person.qualifications.create!(qualification_kind: qualification_kinds(:siegelimker),
      start_at: 6.years.ago)
    expect(build_role(Group::Siegelimker::Siegelimker, siegelimker)).not_to be_valid
  end

  it "is invalid with a qualification that only starts in the future" do
    person.qualifications.create!(qualification_kind: qualification_kinds(:fachperson_bildung),
      start_at: 1.month.from_now)
    expect(build_role(Group::Fachpersonen::FachpersonBildung, fachpersonen)).not_to be_valid
  end

  it "does not require a qualification for other roles" do
    role = build_role(Group::SektionVorstand::Praesident, groups(:vorstand_379))
    expect(role).to be_valid
  end

  it "keeps existing roles valid once the qualification has expired" do
    qualification = person.qualifications.create!(
      qualification_kind: qualification_kinds(:fachperson_bildung), start_at: 1.year.ago
    )
    role = build_role(Group::Fachpersonen::FachpersonBildung, fachpersonen)
    role.save!
    qualification.update!(finish_at: 1.day.ago)

    expect(role.reload.update(start_on: 1.month.ago)).to be(true)
  end
end

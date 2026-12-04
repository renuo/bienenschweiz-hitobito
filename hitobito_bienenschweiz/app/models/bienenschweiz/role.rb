# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

module Bienenschweiz::Role
  extend ActiveSupport::Concern

  # Role types that may only be given to people holding an active qualification of the
  # given kind (identified by its label). The qualification does not grant the role itself.
  REQUIRED_QUALIFICATION_LABELS = {
    "Group::Fachpersonen::FachpersonBildung" => "Qualifikation Fachperson Bildung",
    "Group::Fachpersonen::FachpersonProdukte" => "Qualifikation Fachperson Produkte",
    "Group::Fachpersonen::FachpersonZuchtVermehrung" => "Qualifikation Fachperson Zucht",
    "Group::Siegelimker::Siegelimker" => "Qualifikation Siegelimker/in"
  }.freeze

  included do
    validate :assert_required_qualification, on: :create

    after_save :sync_spesen_sektion, if: :spesen_role?
    after_destroy :sync_spesen_sektion, if: :spesen_role?
  end

  private

  def assert_required_qualification
    label = REQUIRED_QUALIFICATION_LABELS[type]
    return if label.nil? || person.nil? || required_qualification?(label)

    errors.add(:base, :missing_qualification, qualification: label)
  end

  def required_qualification?(label)
    person.qualifications.active
      .joins(qualification_kind: :translations)
      .exists?(qualification_kind_translations: {label:})
  end

  def spesen_role?
    Bienenschweiz::Person::SPESEN_ROLES.include?(type)
  end

  def sync_spesen_sektion
    ::Person.where(id: person_id).find_each(&:sync_spesen_sektion!)
  end
end

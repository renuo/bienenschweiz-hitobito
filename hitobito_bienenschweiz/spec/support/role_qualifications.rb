# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_bienenschweiz.

# Some role types may only be given to people holding a matching qualification
# (see Bienenschweiz::Role::REQUIRED_QUALIFICATION_LABELS).
module RoleQualifications
  module_function

  # Fabricates a role, granting the qualification it requires first.
  def fabricate_role(**attrs)
    grant(attrs[:person], attrs[:type])
    Fabricate(:role, **attrs)
  end

  def grant(person, role_type)
    label = Bienenschweiz::Role::REQUIRED_QUALIFICATION_LABELS[role_type.to_s]
    return if label.nil? || person.nil?

    kind = QualificationKind.joins(:translations)
      .find_by!(qualification_kind_translations: {label:})
    person.qualifications.find_or_create_by!(qualification_kind: kind,
      start_at: 2.years.ago.to_date)
  end
end

# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

# Disables group self registration (sign-up wizard, self inscription, login page link,
# JSON:API self registrations) while it is turned off via Bienenschweiz::SelfRegistration.
# The per-group configuration is kept and takes effect again once re-enabled.
module Bienenschweiz::GroupSelfRegistration
  def self_registration_active?
    !Bienenschweiz::SelfRegistration.groups_disabled? && super
  end

  module ClassMethods
    def self_registration_active
      Bienenschweiz::SelfRegistration.groups_disabled? ? none : super
    end
  end
end

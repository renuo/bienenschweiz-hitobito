# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

# Global switches (stored on the Dachverband) to temporarily disable self registration
# for events, courses and groups (i.e. creating an account in hitobito). Memoized per request/job, since application_possible? is
# evaluated for every row of an event list.
class Bienenschweiz::SelfRegistration < ActiveSupport::CurrentAttributes
  attribute :settings

  def disabled_for?(event)
    event.course? ? courses_disabled? : events_disabled?
  end

  def events_disabled?
    loaded_settings[:events_disabled]
  end

  def courses_disabled?
    loaded_settings[:courses_disabled]
  end

  def groups_disabled?
    loaded_settings[:groups_disabled]
  end

  private

  def loaded_settings
    self.settings ||= begin
      root = Group::Dachverband.first
      {
        events_disabled: root&.event_self_registration_disabled || false,
        courses_disabled: root&.course_self_registration_disabled || false,
        groups_disabled: root&.group_self_registration_disabled || false
      }
    end
  end
end

# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

# Blocks self registration (including external registration and accepting invitations)
# while it is disabled via Bienenschweiz::SelfRegistration. Participations created by
# event managers are not affected, as they do not depend on application_possible?.
module Bienenschweiz::Event::SelfRegistration
  def application_possible?
    !Bienenschweiz::SelfRegistration.disabled_for?(self) && super
  end

  module ClassMethods
    def application_possible
      scope = super
      if Bienenschweiz::SelfRegistration.courses_disabled?
        scope = scope.where("events.type IS DISTINCT FROM ?", ::Event::Course.sti_name)
      end
      if Bienenschweiz::SelfRegistration.events_disabled?
        scope = scope.where(type: ::Event::Course.sti_name)
      end
      scope
    end
  end
end

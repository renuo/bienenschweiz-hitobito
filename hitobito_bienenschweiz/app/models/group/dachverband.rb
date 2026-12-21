# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_bienenschweiz.

class Group::Dachverband < ::Group
  self.layer = true

  self.event_types = [Event, Event::Course]

  mounted_attr :event_self_registration_disabled, :boolean, default: false,
    category: :registration_toggles
  mounted_attr :course_self_registration_disabled, :boolean, default: false,
    category: :registration_toggles
  mounted_attr :group_self_registration_disabled, :boolean, default: false,
    category: :registration_toggles

  self.default_children = [Group::Mitglieder, Group::Zentralvorstand, Group::Shop,
    Group::BienenZeitung, Group::ThemenbezogeneKontakte, Group::Apiservice, Group::Mitarbeiter]

  children Group::Kantonalverband, Group::Mitglieder, Group::Zentralvorstand, Group::Shop,
    Group::BienenZeitung, Group::ThemenbezogeneKontakte, Group::Apiservice, Group::Mitarbeiter

  ### ROLES

  class AdministratorBienenSchweiz < ::Role
    self.permissions = [:admin, :layer_and_below_full, :layer_and_below_events, :impersonation]
    self.two_factor_authentication_enforced = true
  end

  roles AdministratorBienenSchweiz
end

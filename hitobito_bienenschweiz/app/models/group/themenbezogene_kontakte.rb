# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_bienenschweiz.

class Group::ThemenbezogeneKontakte < ::Group
  ### ROLES

  class Haendler < ::Role
    self.permissions = []
  end

  class Inserenten < ::Role
    self.permissions = []
  end

  class Supervisor < ::Role
    self.permissions = [:layer_and_below_read]
    self.two_factor_authentication_enforced = true
  end

  class WeiterePersonen < ::Role
    self.permissions = []
  end

  roles Haendler, Inserenten, Supervisor, WeiterePersonen
end

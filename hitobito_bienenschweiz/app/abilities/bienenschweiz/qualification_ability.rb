# frozen_string_literal: true

# Copyright (c) 2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

class Bienenschweiz::QualificationAbility < AbilityDsl::Base
  on(Qualification) do
    # Core grants :layer_full and :layer_and_below_full the right to manage qualifications,
    # which would include Admin Kanton and Admin Sektion. At BienenSchweiz only the
    # Dachverband admins may manage qualifications.
    general(:create, :destroy).if_admin
  end
end

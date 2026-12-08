# frozen_string_literal: true

#  Copyright (c) 2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_bienenschweiz.

module Bienenschweiz::PersonalDocument
  extend ActiveSupport::Concern

  included do
    scope :list, -> { order(created_at: :desc, id: :desc) }
  end
end

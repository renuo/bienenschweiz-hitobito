# frozen_string_literal: true

# Copyright (c) 2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

describe PersonalDocument do
  let(:person) { Fabricate(:person) }

  describe ".list" do
    it "orders by creation date, newest first" do
      older = Fabricate(:personal_document, person: person, created_at: 2.days.ago)
      newest = Fabricate(:personal_document, person: person, created_at: 1.hour.ago)
      middle = Fabricate(:personal_document, person: person, created_at: 1.day.ago)

      expect(person.personal_documents.list).to eq([newest, middle, older])
    end
  end
end

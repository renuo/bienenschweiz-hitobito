# frozen_string_literal: true

#  Copyright (c) 2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"

RSpec.describe Person::PersonalDocumentsController, type: :request do
  let(:sektion) { groups(:aarau_und_umgebung) }
  let(:admin) { people(:admin) }
  let(:person) { Fabricate(:person) }

  before do
    roles(:admin)
    sign_in(admin)
  end

  describe "#index" do
    before do
      Fabricate(:personal_document, person:, description: "Older", created_at: 2.days.ago)
      Fabricate(:personal_document, person:, description: "Newest", created_at: 1.hour.ago)
      Fabricate(:personal_document, person:, description: "Middle", created_at: 1.day.ago)
    end

    it "lists the newest document first" do
      get group_person_personal_documents_path(sektion, person)

      rows = Capybara.string(response.body).all("tbody tr").map(&:text)
      expect(rows).to match([/Newest/, /Middle/, /Older/])
    end
  end
end

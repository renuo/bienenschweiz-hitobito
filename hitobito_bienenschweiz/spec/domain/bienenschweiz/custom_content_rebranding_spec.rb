# frozen_string_literal: true

# Copyright (c) 2012-2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

describe Bienenschweiz::CustomContentRebranding do
  describe ".rebrand" do
    it "replaces hitobito regardless of case" do
      expect(described_class.rebrand("[Hitobito] Fehlerbericht von hitobito"))
        .to eq("[Beecor] Fehlerbericht von Beecor")
    end

    it "replaces hitobito at the end of a sentence" do
      expect(described_class.rebrand("Melde dich bei hitobito.")).to eq("Melde dich bei Beecor.")
    end

    it "keeps placeholders, urls and e-mail addresses" do
      text = "<a href='{hitobito-log-url}'>Log</a> https://hitobito.com info@hitobito.ch"

      expect(described_class.rebrand(text)).to eq(text)
    end

    it "keeps nil" do
      expect(described_class.rebrand(nil)).to be_nil
    end
  end

  describe "#run" do
    let(:content) { custom_contents(:login) }
    let(:translation) { content.translations.find_by(locale: :de) }

    before do
      translation.update_columns(label: "Hitobito Login", subject: "Willkommen bei hitobito")
      translation.body.update!(body: "Dein Login für hitobito: {login-url}")
    end

    it "rebrands label, subject and body" do
      described_class.new.run

      translation.reload
      expect(translation.label).to eq("Beecor Login")
      expect(translation.subject).to eq("Willkommen bei Beecor")
      expect(translation.body.to_plain_text).to eq("Dein Login für Beecor: {login-url}")
    end

    it "leaves other texts untouched" do
      other = custom_contents(:notes).translations.first
      other.body.update!(body: "Notizen auf https://hitobito.com")

      expect { described_class.new.run }
        .to not_change { other.reload.attributes }
        .and not_change { other.body.reload.updated_at }
    end
  end
end

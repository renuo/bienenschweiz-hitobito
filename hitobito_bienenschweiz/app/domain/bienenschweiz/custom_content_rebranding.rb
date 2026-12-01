# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

# The app is called Beecor, so the core's custom contents (Einstellungen > Texte) must not
# mention hitobito. Placeholders like {hitobito-log-url}, URLs and e-mail addresses are kept.
class Bienenschweiz::CustomContentRebranding
  APP_NAME = "Beecor"
  TRANSLATED_ATTRS = %w[label subject].freeze
  PATTERN = /(?<![\w{\/.@-])hitobito(?![\w}\/@-]|\.\w)/i

  def self.rebrand(text)
    text&.gsub(PATTERN, APP_NAME)
  end

  def run
    rebrand_translations
    rebrand_bodies
  end

  private

  def rebrand_translations
    CustomContent::Translation.find_each do |translation|
      rebranded = TRANSLATED_ATTRS.index_with { |attr| self.class.rebrand(translation[attr]) }
      translation.update_columns(rebranded) if rebranded != translation.slice(*TRANSLATED_ATTRS)
    end
  end

  def rebrand_bodies
    bodies = ActionText::RichText.where(record_type: CustomContent::Translation.sti_name)
    bodies.find_each do |rich_text|
      html = rich_text.body_before_type_cast
      rebranded = self.class.rebrand(html)
      rich_text.update!(body: rebranded) if rebranded != html
    end
  end
end

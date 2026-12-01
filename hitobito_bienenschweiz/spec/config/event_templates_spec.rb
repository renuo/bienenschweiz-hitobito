# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"

# The events controller loads these files with YAML.safe_load_file. A template
# dumped with serialized Ruby objects (e.g. an ActionText::RichText description)
# crashes the new event form, so every shipped template must stay plain YAML.
describe "shipped event templates" do
  files = %w[event_kind_templates event_templates].flat_map do |dir|
    Dir.glob(HitobitoBienenschweiz::Wagon.root.join("config", dir, "*.yml"))
  end

  files.each do |file|
    relative = Pathname(file).relative_path_from(HitobitoBienenschweiz::Wagon.root)

    it "#{relative} is safe-loadable plain YAML" do
      template = YAML.safe_load_file(file)
      expect(template).to be_a(Hash)
      expect(template["description"]).to be_nil.or be_a(String)
    end
  end
end

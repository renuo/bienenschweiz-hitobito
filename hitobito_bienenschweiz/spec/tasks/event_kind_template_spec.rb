# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

require "spec_helper"
require "rake"

describe "event template rake tasks" do
  before(:all) do
    Rake::Task.define_task(:environment) unless Rake::Task.task_defined?(:environment)
    unless Rake::Task.task_defined?("bienenschweiz:event_kind_template:dump")
      load HitobitoBienenschweiz::Wagon.root.join("lib", "tasks", "event_kind_template.rake").to_s
    end
  end

  let(:group) { groups(:root) }

  def dump(name, id)
    task = Rake::Task["bienenschweiz:#{name}:dump"]
    task.reenable
    stdout = StringIO.new
    $stdout = stdout
    task.invoke(id)
    YAML.safe_load(stdout.string)
  ensure
    $stdout = STDOUT
  end

  describe "event_kind_template:dump" do
    let(:course) do
      Fabricate(:course, kind: Fabricate(:event_kind), groups: [group],
        description: "<div>Hallo <b>Imker</b></div>",
        waiting_list: false, automatic_assignment: true, priorization: false)
    end

    subject(:template) { dump("event_kind_template", course.id) }

    it "dumps false booleans that default to true" do
      expect(template).to include("waiting_list" => false)
    end

    it "dumps every boolean setting of the course" do
      expect(template).to include("automatic_assignment" => true, "priorization" => false,
        "diploma_only_leader" => false, "show_in_bienenzeitung" => false)
    end

    it "does not dump the canceled state" do
      expect(template).not_to have_key("canceled")
    end

    it "dumps the rich text description as its html body" do
      expect(template["description"]).to eq("<div>Hallo <b>Imker</b></div>")
    end
  end

  describe "event_template:dump" do
    let(:event) do
      Fabricate(:event, groups: [group], show_in_bienenzeitung: false, globally_visible: false)
    end

    subject(:template) { dump("event_template", event.id) }

    it "dumps false booleans" do
      expect(template).to include("show_in_bienenzeitung" => false, "globally_visible" => false)
    end

    it "does not dump course-only booleans" do
      expect(template).not_to have_key("waiting_list")
    end
  end
end

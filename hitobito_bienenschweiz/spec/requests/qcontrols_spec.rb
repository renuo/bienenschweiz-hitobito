# frozen_string_literal: true

#  Copyright (c) 2023, BienenSchweiz. This file is part of
#  hitobito and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito.

require "spec_helper"

RSpec.describe QcontrolsController, type: :request do
  let(:root) { Group.root }
  let(:sektion) { groups(:aarau_und_umgebung) }
  let(:verband) { groups(:aargauer_kantonalverband) }
  let(:admin) { people(:admin) }

  let(:beekeeper) { Fabricate(:person) }
  let(:fachperson_produkte) { Fabricate(:person) }
  let(:siegelimker_group) { Fabricate(:group, parent: sektion, type: Group::Siegelimker.sti_name) }

  before do
    roles(:admin)
    sign_in(admin)
    RoleQualifications.fabricate_role(person: beekeeper, group: siegelimker_group,
      type: Group::Siegelimker::Siegelimker.sti_name)
    fachpersonen = Fabricate(:group, parent: sektion, type: Group::Fachpersonen.sti_name)
    RoleQualifications.fabricate_role(person: fachperson_produkte, group: fachpersonen,
      type: Group::Fachpersonen::FachpersonProdukte.sti_name)
  end

  describe "#index" do
    let!(:qcontrols) {
      [
        Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
          control_date: Date.new(2023, 1, 1), with_voucher: true),
        Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
          control_date: Date.new(2023, 2, 1), with_voucher: false),
        Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
          control_date: Date.new(2023, 3, 1), with_voucher: true),
        Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
          control_date: Date.new(2023, 4, 1), with_voucher: false)
      ]
    }

    it "shows the person's name as title" do
      get group_person_qcontrols_path(sektion, beekeeper)
      expect(Capybara.string(response.body)).to have_css("h1", text: beekeeper.to_s)
    end

    it "shows the qcontrols" do
      get group_person_qcontrols_path(sektion, beekeeper)
      expect(response).to have_http_status(:ok)
      qcontrols.each do |qcontrol|
        expect(response.body).to include(qcontrol.control_date.strftime("%d.%m.%Y"))
      end
    end

    it "lists the qcontrols with the newest control date first" do
      get group_person_qcontrols_path(sektion, beekeeper)
      dates = Capybara.string(response.body).all("tbody tr").map do |row|
        row.text[/\d{2}\.\d{2}\.\d{4}/]
      end
      expect(dates).to eq(%w[01.04.2023 01.03.2023 01.02.2023 01.01.2023])
    end

    context "with a qcontrol that has an uploaded document" do
      let!(:qcontrol_with_doc) {
        q = Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
          control_date: Date.new(2023, 6, 1))
        q.document.attach(
          io: Rails.root.join("spec", "fixtures", "files", "logo-icon.png").open,
          filename: "pruefung.png", content_type: "image/png"
        )
        q
      }

      it "shows a download link for the document" do
        get group_person_qcontrols_path(sektion, beekeeper)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("pruefung.png")
      end
    end

    context "with a qcontrol that has an author" do
      let(:author) { Fabricate(:person) }
      let!(:qcontrol_with_author) {
        Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
          control_date: Date.new(2023, 7, 1), author: author)
      }

      it "shows a link to the author" do
        get group_person_qcontrols_path(sektion, beekeeper)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(person_path(author))
      end
    end

    context "with passed qcontrols" do
      let!(:passed_qcontrol) {
        Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
          control_date: Date.new(2023, 5, 1), control_state: "passed")
      }

      it "shows a certificate link" do
        get group_person_qcontrols_path(sektion, beekeeper)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(certificate_group_person_qcontrol_path(sektion, beekeeper,
          passed_qcontrol))
      end
    end
  end

  describe "#new" do
    it "renders the new qcontrol form" do
      get new_group_person_qcontrol_path(sektion, beekeeper)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Betriebsprüfung")
      expect(response.body).to include(sektion.name)
    end

    context "with fachpersonen produkte in several sektionen" do
      let(:other_sektion) { groups(:aargauisches_seetal) }
      let(:fux) { Fabricate(:person, first_name: "Claudio", last_name: "Fux") }
      let(:abt) { Fabricate(:person, first_name: "Anna", last_name: "Abt") }

      def add_fachperson_produkte(person, sektion)
        fachpersonen = Fabricate(:group, parent: sektion, type: Group::Fachpersonen.sti_name)
        RoleQualifications.fabricate_role(person:, group: fachpersonen,
          type: Group::Fachpersonen::FachpersonProdukte.sti_name)
      end

      before do
        sektion.update_columns(code: 2304)
        other_sektion.update_columns(code: 1100)
        fachperson_produkte.update_columns(first_name: "Zora", last_name: "Zen")
        add_fachperson_produkte(fux, sektion)
        add_fachperson_produkte(fux, other_sektion)
        add_fachperson_produkte(abt, sektion)
      end

      it "lists each person once per sektion, sorted by sektion code and name" do
        get new_group_person_qcontrol_path(sektion, beekeeper)

        options = Capybara.string(response.body)
          .all("select#qcontrol_inspector_id option").map { |o| [o.text, o.value] }
        expect(options).to eq([
          ["1100 Fux Claudio", fux.id.to_s],
          ["2304 Abt Anna", abt.id.to_s],
          ["2304 Fux Claudio", fux.id.to_s],
          ["2304 Zen Zora", fachperson_produkte.id.to_s]
        ])
      end
    end
  end

  describe "#create" do
    let(:qcontrol_params) do
      {
        group_id: sektion.id,
        inspector_id: fachperson_produkte.id,
        control_date: Date.new(2023, 5, 1),
        with_voucher: true,
        control_state: "passed"
      }
    end

    it "creates a new qcontrol" do
      expect do
        post group_person_qcontrols_path(sektion, beekeeper), params: {qcontrol: qcontrol_params}
      end.to change { Qcontrol.count }.by(1)

      qcontrol = Qcontrol.last
      expect(qcontrol).to be_present
      expect(qcontrol.group).to eq(sektion)
      expect(qcontrol.person).to eq(beekeeper)
      expect(qcontrol.inspector).to eq(fachperson_produkte)
      expect(qcontrol.control_date).to eq(Date.new(2023, 5, 1))
      expect(qcontrol.with_voucher).to eq(true)
      expect(qcontrol.control_state).to eq("passed")
      expect(qcontrol.author).to eq(admin)
      expect(qcontrol.author_name).to eq(admin.full_name)
    end

    context "when the params are invalid" do
      let(:qcontrol_params) do
        {
          group_id: sektion.id,
          inspector_id: fachperson_produkte.id,
          control_date: nil, # invalid control date
          with_voucher: true,
          control_state: "passed"
        }
      end

      it "does not create a new qcontrol and renders the form with errors" do
        expect do
          post group_person_qcontrols_path(sektion, beekeeper), params: {qcontrol: qcontrol_params}
        end.not_to change { Qcontrol.count }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Betriebsprüfung")
        expect(response.body).to include("Kontrolldatum muss ausgefüllt werden")
      end
    end
  end

  describe "#checklist" do
    let!(:qcontrol) {
      Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
        control_date: Date.new(2023, 1, 1), control_state: "passed")
    }

    it "sends the checklist pdf inline" do
      get checklist_group_person_qcontrol_path(sektion, beekeeper, qcontrol)
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("application/pdf")
      expect(response.headers["Content-Disposition"]).to include("inline")
      expect(response.headers["Content-Disposition"])
        .to include(Export::Pdf::Qcontrol::Checklist.filename(qcontrol))
    end
  end

  describe "#certificate" do
    let!(:qcontrol) {
      Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
        control_date: Date.new(2023, 1, 1), control_state: "passed")
    }

    it "sends the certificate pdf inline" do
      get certificate_group_person_qcontrol_path(sektion, beekeeper, qcontrol)
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("application/pdf")
      expect(response.headers["Content-Disposition"]).to include("inline")
      expect(response.headers["Content-Disposition"])
        .to include(Export::Pdf::Qcontrol::Certificate.filename(qcontrol))
    end

    context "as a person without layer_and_below_full" do
      let(:reader) { Fabricate(:person) }

      before { sign_in(reader) }

      it "raises access denied" do
        expect {
          get certificate_group_person_qcontrol_path(sektion, beekeeper, qcontrol)
        }.to raise_error(CanCan::AccessDenied)
      end
    end
  end

  describe "#destroy" do
    let!(:qcontrol) {
      Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
        control_date: Date.new(2023, 1, 1), with_voucher: true)
    }

    it "destroys the qcontrol" do
      expect do
        delete group_person_qcontrol_path(sektion, beekeeper, qcontrol)
      end.to change { Qcontrol.count }.by(-1)
    end
  end

  describe "left nav visibility" do
    let(:sektion_admin_group) { groups(:sektion_admin_381) }
    let(:sektion_admin_person) do
      Fabricate(Group::SektionAdministrator::AdminSektion.name.to_sym,
        group: sektion_admin_group).person
    end
    let!(:qcontrol) {
      Fabricate(:qcontrol, person: beekeeper, inspector: fachperson_produkte, group: sektion,
        control_date: Date.new(2023, 1, 1))
    }

    before do
      sign_out :person
      sign_in(sektion_admin_person)
    end

    it "does not show the manage orphans nav link for non-admin users" do
      get group_person_qcontrols_path(sektion, beekeeper)
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include(orphan_qcontrols_path)
    end
  end
end

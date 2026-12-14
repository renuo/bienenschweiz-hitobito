# frozen_string_literal: true

# Copyright (c) 2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

class QcontrolsController < CrudController
  self.nesting = Group, Person

  self.permitted_attrs = [:group_id, :inspector_id, :control_date, :with_voucher, :control_state,
    :document]

  decorates :group, :person

  # load parents before authorization
  prepend_before_action :parent
  before_render_form :load_inspectors
  before_render_form :load_sektionen

  # skip authorization for create to assign_attributes before authorization
  skip_authorize_resource only: [:create]

  def create
    assign_attributes
    authorize!(:create, entry)
    entry.author = current_user
    if save_entry
      redirect_to(group_person_path(@group, @person))
    else
      respond_with(entry)
    end
  end

  def destroy
    super(location: person_path(@person))
  end

  def checklist
    pdf = Export::Pdf::Qcontrol::Checklist.new(entry).render
    filename = Export::Pdf::Qcontrol::Checklist.filename(entry)

    send_data pdf, type: :pdf, disposition: "inline", filename: filename
  end

  def certificate
    pdf = Export::Pdf::Qcontrol::Certificate.new(entry).render
    filename = Export::Pdf::Qcontrol::Certificate.filename(entry)
    send_data pdf, type: :pdf, disposition: "inline", filename: filename
  end

  private

  def build_entry
    @person.qcontrols.build
  end

  # A person may be Fachperson Produkte in several sektionen, but is listed only once.
  def load_inspectors
    inspector_roles = Role.where(type: Group::Fachpersonen::FachpersonProdukte.sti_name)
    @inspectors = Person
      .where(id: inspector_roles.select(:person_id))
      .order(:last_name, :first_name)
      .map { |person| [[person.last_name, person.first_name].compact_blank.join(" "), person.id] }
  end

  def load_sektionen
    siegelimker_groups = @person.groups
      .where(type: Group::Siegelimker.sti_name)
      .where(roles: {type: [Group::Siegelimker::Siegelimker.sti_name]})
    @sektionen = Group::Sektion.where(id: siegelimker_groups.select(:parent_id))
  end
end

# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_bienenschweiz.

module HitobitoBienenschweiz
  class Wagon < Rails::Engine
    include Wagons::Wagon

    # Set the required application version.
    app_requirement ">= 0"

    # Add a load path for this specific wagon
    config.autoload_paths += %W[
      #{config.root}/app/abilities
      #{config.root}/app/decorators
      #{config.root}/app/domain
      #{config.root}/app/jobs
    ]

    config.action_mailer.preview_paths << "#{config.root}/spec/mailers/previews"

    config.to_prepare do # rubocop:disable Metrics/BlockLength
      # extend application classes here
      JobManager.wagon_jobs += [QcontrolsVerifierJob]

      Group.include Bienenschweiz::Group
      Group.prepend Bienenschweiz::GroupSelfRegistration
      Group.singleton_class.prepend Bienenschweiz::GroupSelfRegistration::ClassMethods
      Person.include Bienenschweiz::Person
      PersonalDocument.include Bienenschweiz::PersonalDocument
      Role.include Bienenschweiz::Role
      PeopleController.prepend Bienenschweiz::PeopleController
      GroupDecorator.prepend Bienenschweiz::GroupDecorator
      People::UpdateAfterRoleChangeJob.prepend Bienenschweiz::UpdateAfterRoleChangeJob
      MailConfig.singleton_class.prepend Bienenschweiz::MailConfig
      Imap::Connector.prepend Bienenschweiz::ImapConnector
      MailingList.prepend Bienenschweiz::MailingListPlusAddressing::ListAddress
      Imap::Mail.prepend Bienenschweiz::MailingListPlusAddressing::InboundMail
      MailingLists::BulkMail::Retriever.prepend Bienenschweiz::MailingListPlusAddressing::Retriever
      MailingLists::BulkMail::ImapMailValidator.prepend(
        Bienenschweiz::MailingListPlusAddressing::Validator
      )
      Messages::BulkMail::MailFactory.prepend Bienenschweiz::MailingListPlusAddressing::MailFactory

      # Additional gender option "divers".
      Bienenschweiz::Genders.register!

      permissions = [:layer_contacts, :layer_events, :layer_and_below_events]
      Role::Types::Permissions.push(*permissions)
      AbilityDsl::UserContext::GROUP_PERMISSIONS.push(*permissions)
      AbilityDsl::UserContext::LAYER_PERMISSIONS.push(*permissions)
      GroupBasedReadables.same_layer_permissions << :layer_contacts
      PersonLayerWritables.same_layer_permissions << :layer_contacts

      NavigationHelper::MAIN << {label: :qcontrols,
       url: :orphan_qcontrols_path,
       icon_name: "list-check",
       if: ->(_) { can?(:manage_orphans, Qcontrol) },
       active_for: %w[orphan_qcontrols]}

      NavigationHelper::ADMIN_GROUPS[:bees] = {
        heading: "admins.show.bees",
        items: [
          NavigationHelper::Item.new(model: SupervisionType, path: :supervision_types_path),
          NavigationHelper::Item.new(model: Signature, path: :signatures_path),
          NavigationHelper::Item.new(label: "navigation.admin/magazine_subscription_reports",
            path: :magazine_subscription_reports_path,
            if: ->(_) { can?(:index_report, MagazineSubscription) }),
          NavigationHelper::Item.new(model: ExternalInvoiceRun, path: :external_invoice_runs_path)
        ]
      }

      # Keep the "Kurse" main nav section active/expanded while on the
      # feedback report, whose link is added to its left nav via
      # Sheet::FeedbackReport (see app/helpers/sheet/feedback_report.rb).
      courses_item = NavigationHelper::MAIN.find { |item| item[:label] == :courses }
      courses_item[:active_for] += %w[feedback_reports]

      GroupResource.include Bienenschweiz::GroupResource
      PersonResource.include Bienenschweiz::PersonResource
      RoleResource.include Bienenschweiz::RoleResource
      EventResource.include Bienenschweiz::EventResource

      PeopleController.permitted_attrs += [
        :salutation,
        :hive_count,
        :honey_yield,
        :export_to_website,
        :num_ad_boards,
        :num_ad_boards_legacy,
        :show_email_on_website,
        :abacus_subject_key
      ]

      GroupsController.permitted_attrs += [:code, :member_count]
      Role.used_attributes += [:export_to_website]
      EventsController.permitted_attrs += [:export_to_website, :show_in_bienenzeitung]
      Event.used_attributes += [:export_to_website, :show_in_bienenzeitung]
      Event::Course.used_attributes += [:show_in_bienenzeitung]
      Export::Tabular::Events::List.prepend Bienenschweiz::Export::Tabular::Events::List
      Event.used_attributes += [:group_ids]
      Event.include Bienenschweiz::Event::EventType
      Event.prepend Bienenschweiz::Event::SelfRegistration
      Event.singleton_class.prepend Bienenschweiz::Event::SelfRegistration::ClassMethods
      Event.used_attributes += [:event_type]
      EventsController.permitted_attrs += [:event_type]
      # Event::Course keeps its own copy of used_attributes, so remove from both.
      signature_attrs = [:signature, :signature_confirmation, :signature_confirmation_text]
      Event.used_attributes -= signature_attrs + [:guest_limit]
      Event::Course.used_attributes -= signature_attrs
      Event.prepend Bienenschweiz::ClearsArrayColumnValidators
      Event::Course.prepend Bienenschweiz::ClearsArrayColumnValidators
      Event::Kind.include Bienenschweiz::Event::Kind
      Event::KindsController.permitted_attrs += [:kas_fee_code, :kas_fixed_fee,
        :kas_instructor_fees, :grants_trial_subscription]
      Event::Qualifier.prepend Bienenschweiz::Event::Qualifier
      Event::ParticipationsController.prepend Bienenschweiz::Event::ParticipationsController
      EventParticipationsHelper.include Bienenschweiz::EventParticipationsHelper

      Event::Question.include Bienenschweiz::Event::Question
      Event::Participation.prepend Bienenschweiz::Event::Participation
      Event::Answer.prepend Bienenschweiz::Event::Answer
      Event::ParticipationDecorator.prepend Bienenschweiz::Event::ParticipationDecorator

      event_question_attrs = EventsController.permitted_attrs.find { |attr| attr.is_a?(Hash) }
      [:application_questions_attributes, :admin_questions_attributes].each do |key|
        event_question_attrs[key] += [:relevance]
      end

      PersonReadables.prepend Bienenschweiz::PersonReadables
      Sheet::Person.prepend Bienenschweiz::Sheet::Person
      Ability.prepend Bienenschweiz::Ability
      Ability.store.register Bienenschweiz::PersonAbility
      Ability.store.register Bienenschweiz::GroupAbility
      Ability.store.register Bienenschweiz::RoleAbility
      Ability.store.register Bienenschweiz::EventAbility
      Ability.store.register Bienenschweiz::EventParticipationAbility
      Ability.store.register Bienenschweiz::EventRoleAbility
      Ability.store.register Bienenschweiz::EventInvitationAbility
      Ability.store.register Bienenschweiz::EventApplicationAbility
      Ability.store.register Bienenschweiz::QualificationAbility
      Ability.store.register SignatureAbility
      Ability.store.register DiplomaAbility
      Ability.store.register QcontrolAbility
      Ability.store.register MemoAbility
      Ability.store.register MagazineSubscriptionAbility
      Ability.store.register SupervisionAbility
      Ability.store.register SupervisionTypeAbility
      Ability.store.register FeedbackRoundAbility
      Ability.store.register SiegelimkerProfileAbility
      Ability.store.register ExternalInvoiceAbility
      Ability.store.register ExternalInvoiceRunAbility
      ApiScopeAbility::REQUIRED_SCOPES[:ExternalInvoice] = :invoices

      HitobitoLogEntry.categories += [ExternalInvoice::ERROR_CATEGORY]
      HitobitoLogEntry.include Bienenschweiz::HitobitoLogEntry
      JobManager.wagon_jobs += [Invoices::Abacus::CreateMagazineSubscriptionInvoicesJob]

      TableDisplay.register_column(Person, TableDisplays::PublicColumn, :canton_short)
      Person::FILTER_ATTRS << [:canton_short, :string]

      Event::Kind.include Bienenschweiz::Event::Kind
      Event::KindsController.permitted_attrs += [:abbreviation]
      Event::Course.prepend Bienenschweiz::Event::Course
      Event::KindCategory.include Bienenschweiz::Event::KindCategory
      EventsController.prepend Bienenschweiz::EventsController
      HealthzController.prepend Bienenschweiz::HealthzController
      OidcClaimSetup.prepend Bienenschweiz::OidcClaimSetup
      Event::KindCategoriesController.permitted_attrs += [:layer_group_type]
      Sheet::Event.prepend Bienenschweiz::Sheet::Event

      ActionView::Template.register_template_handler :axlsx,
        Bienenschweiz::AxlsxTemplateHandler.new
    end

    initializer "bienenschweiz.add_settings" do |_app|
      Settings.add_source!(File.join(paths["config"].existent, "settings.yml"))
      Settings.reload!
    end

    initializer "bienenschweiz.add_inflections" do |_app|
      ActiveSupport::Inflector.inflections do |inflect|
        # inflect.irregular "census", "censuses"
      end
    end

    initializer "bienenschweiz.onlylogs", before: :initialize_logger do
      if Rails.env.production?
        # :nocov:
        require "onlylogs"
        Rails.application.configure do
          config.logger = ::Onlylogs::HttpLogger.new
        end
        # :nocov:
      end
    end

    initializer "bienenschweiz.log_format", after: :load_config_initializers do |app|
      if Rails.env.production?
        # :nocov:
        app.config.lograge.formatter = Lograge::Formatters::KeyValue.new
        # :nocov:
      end
    end

    private

    def seed_fixtures
      # :nocov:
      fixtures = root.join("db", "seeds")
      ENV["NO_ENV"] ? [fixtures] : [fixtures, File.join(fixtures, Rails.env)] # rubocop:disable Rails/EnvironmentVariableAccess -- This is initialization
      # :nocov:
    end
  end
end

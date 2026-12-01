# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

# Abo der Bienenzeitung (bienenzeitung.ch) einer Person.
class MagazineSubscription < ApplicationRecord
  include I18nEnums

  SUBSCRIPTION_TYPES = %w[
    abo
    abo_eur
    gratis_abo
    online_abo
    geschenk_abo
    buchhaendler_abo
  ].freeze

  # Abbestellungsgründe gemäss Codeliste der Bienenzeitung.
  CANCELLATION_REASONS = %w[
    biwe
    dopp
    gesg
    gest
    hoal
    jahr
    kint
    ogru
    ret
    zahl
    zeit
  ].freeze

  belongs_to :person
  belongs_to :gifter, class_name: "Person", optional: true
  has_many :external_invoices, as: :link, class_name: "ExternalInvoice::Magazine",
    dependent: :restrict_with_error, inverse_of: :link

  i18n_enum :subscription_type, SUBSCRIPTION_TYPES, queries: true
  i18n_enum :cancellation_reason, CANCELLATION_REASONS

  validates_by_schema
  validates :gifter, presence: true, if: :geschenk_abo?
  validates :gifter_id, absence: true, unless: :geschenk_abo?
  validates :amount, numericality: {only_integer: true, greater_than: 0,
                                    less_than: 2_147_483_648, allow_nil: true}
  validates :cancellation_reason, presence: true, if: -> { end_date.present? }
  validates :cancellation_reason, absence: true, unless: -> { end_date.present? }
  validate :assert_end_date_after_start_date
  validate :assert_person_is_subscriber, on: :create

  after_save :cancel_invoices_after_end_date, if: :saved_change_to_end_date?

  scope :list, -> { order(start_date: :desc, id: :desc) }
  scope :active, lambda { |date = Time.zone.today|
    where(start_date: ..date).where("end_date IS NULL OR end_date >= ?", date)
  }

  # Every Abo running at any point during the range: started on or before it ends and
  # either still open or ended on or after it begins.
  scope :active_between, lambda { |range|
    where(start_date: ..range.end)
      .where(arel_table[:end_date].eq(nil).or(arel_table[:end_date].gteq(range.begin)))
  }

  scope :active_in_month, ->(date) { active_between(date.all_month) }

  scope :active_on, ->(date) { active_between(date..date) }

  # Gift subscriptions are invoiced to the gifter, all others to the subscriber.
  def billing_person
    gifter || person
  end

  def to_s
    [subscription_type_label, start_date && I18n.l(start_date)].compact.join(", ")
  end

  # In-memory counterpart of the active_on scope, for preloaded subscriptions.
  def active_on?(date)
    start_date <= date && (end_date.nil? || end_date >= date)
  end

  # Start of the next period to invoice. Periods last one year from the start date.
  # The first period is invoiced as well while it is running (even if it already
  # started), unless its invoice was created manually (e.g. by the shop).
  def next_period_start(date = Time.zone.today)
    return start_date if first_period_to_invoice?(date)

    years = [date.year - start_date.year, 1].max
    period_start = start_date + years.years
    (period_start < date) ? start_date + (years + 1).years : period_start
  end

  private

  # Uses the loaded external_invoices, so they can be preloaded for many subscriptions.
  # Draft invoices of the first period still have to be (re-)submitted.
  def first_period_to_invoice?(date)
    return false if first_invoice_manual?
    return false if date >= start_date + 1.year

    external_invoices.none? { |invoice| invoice.period_start == start_date && !invoice.draft? }
  end

  def cancel_invoices_after_end_date
    return if end_date.nil?

    external_invoices.where(period_start: end_date.next_day..)
      .where(state: %w[draft open error]).find_each do |invoice|
      cancel_in_abacus = invoice.cancellable?
      invoice.update!(state: :cancelled)
      Invoices::Abacus::CancelInvoiceJob.new(invoice).enqueue! if cancel_in_abacus
    end
  end

  def assert_end_date_after_start_date
    return if start_date.blank? || end_date.blank?

    errors.add(:end_date, :not_after_start_date) if end_date < start_date
  end

  def assert_person_is_subscriber
    return if person.blank?
    return if person.roles.exists?(type: Group::BienenZeitung::Abonnent.sti_name)

    errors.add(:person, :not_subscriber)
  end
end

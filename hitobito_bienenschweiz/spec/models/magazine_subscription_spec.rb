# frozen_string_literal: true

# Copyright (c) 2026. BienenSchweiz. This file is part of
# hitobito_bienenschweiz and licensed under the Affero General Public License version 3
# or later. See the COPYING file at the top-level directory or at
# https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz

require "spec_helper"

describe MagazineSubscription do
  subject(:subscription) do
    Fabricate.build(:magazine_subscription, person: Fabricate(:magazine_subscriber))
  end

  it { is_expected.to be_valid }

  it "defaults amount to 1" do
    expect(described_class.new.amount).to eq(1)
  end

  it "is invalid without a start_date" do
    subscription.start_date = nil
    expect(subscription).not_to be_valid
  end

  it "is invalid without a subscription_type" do
    subscription.subscription_type = nil
    expect(subscription).not_to be_valid
  end

  it "is invalid with an unknown subscription_type" do
    subscription.subscription_type = "papier_abo"
    expect(subscription).not_to be_valid
  end

  it "is invalid without an amount" do
    subscription.amount = nil
    expect(subscription).not_to be_valid
  end

  it "is invalid with an amount of zero" do
    subscription.amount = 0
    expect(subscription).not_to be_valid
  end

  it "reports every mandatory field once when nothing is filled in" do
    record = described_class.new

    expect(record).not_to be_valid
    expect(record.errors.full_messages).to contain_exactly(
      "Person muss ausgefüllt werden",
      "Startdatum muss ausgefüllt werden",
      "Abomodell muss ausgefüllt werden"
    )
  end

  it "is invalid without a person" do
    subscription.person = nil
    expect(subscription).not_to be_valid
  end

  describe "gifter" do
    it "stores a gifting person without requiring a subscriber role" do
      subscription.subscription_type = "geschenk_abo"
      subscription.gifter = Fabricate(:person)
      subscription.save!

      expect(subscription.reload.gifter).to be_present
    end

    it "requires a gifting person for gift subscriptions" do
      subscription.subscription_type = "geschenk_abo"

      expect(subscription).not_to be_valid
      expect(subscription.errors[:gifter]).to include("muss ausgefüllt werden")
    end

    (MagazineSubscription::SUBSCRIPTION_TYPES - ["geschenk_abo"]).each do |type|
      it "rejects a gifting person for #{type}" do
        subscription.subscription_type = type
        subscription.gifter = Fabricate(:person)

        expect(subscription).not_to be_valid
        expect(subscription.errors[:gifter_id]).to include("darf nicht ausgefüllt werden")
      end
    end

    it "is the billing person of gift subscriptions" do
      gifter = Fabricate(:person)
      subscription.assign_attributes(subscription_type: "geschenk_abo", gifter:)

      expect(subscription.billing_person).to eq(gifter)
    end

    it "leaves the subscriber as billing person of other subscriptions" do
      expect(subscription.billing_person).to eq(subscription.person)
    end

    it "rejects a gift subscription referencing a nonexistent person" do
      subscription.subscription_type = "geschenk_abo"
      subscription.gifter_id = -1

      expect(subscription).not_to be_valid
      expect(subscription.errors[:gifter]).to be_present
    end
  end

  describe "person" do
    it "is invalid for a person without the Abonnent/in role" do
      subscription.person = Fabricate(:person)

      expect(subscription).not_to be_valid
      expect(subscription.errors.full_messages)
        .to include("Person muss zuerst als Abonnent/in erfasst werden")
    end

    it "is invalid for a person whose Abonnent/in role has ended" do
      subscription.person.roles.first.update!(end_on: 1.day.ago)

      expect(subscription).not_to be_valid
      expect(subscription.errors[:person]).to be_present
    end

    it "keeps an existing subscription valid once the role has ended" do
      subscription.save!
      subscription.person.roles.first.update!(end_on: 1.day.ago)

      expect(subscription.reload).to be_valid
    end
  end

  it "is valid without an end_date and cancellation_reason" do
    subscription.end_date = nil
    subscription.cancellation_reason = nil
    expect(subscription).to be_valid
  end

  it "is invalid when end_date is before start_date" do
    subscription.start_date = Date.new(2026, 5, 1)
    subscription.end_date = Date.new(2026, 4, 30)
    expect(subscription).not_to be_valid
    expect(subscription.errors[:end_date]).to be_present
  end

  it "is valid when end_date equals start_date" do
    subscription.start_date = Date.new(2026, 5, 1)
    subscription.end_date = Date.new(2026, 5, 1)
    subscription.cancellation_reason = "kint"
    expect(subscription).to be_valid
  end

  describe "cancellation_reason" do
    it "is required as soon as an end_date is set" do
      subscription.end_date = subscription.start_date + 1.year
      subscription.cancellation_reason = nil

      expect(subscription).not_to be_valid
      expect(subscription.errors.full_messages)
        .to include("Abbestellungsgrund muss ausgefüllt werden")
    end

    it "is valid with an end_date and a known reason" do
      subscription.end_date = subscription.start_date + 1.year
      subscription.cancellation_reason = "gest"

      expect(subscription).to be_valid
    end

    it "is invalid with an unknown reason" do
      subscription.cancellation_reason = "umzug"

      expect(subscription).not_to be_valid
      expect(subscription.errors[:cancellation_reason]).to be_present
    end

    it "translates the reason" do
      subscription.cancellation_reason = "ret"

      expect(subscription.cancellation_reason_label)
        .to eq("RET (Retoure Post, keine neue Adresse gefunden)")
    end

    it "has a label for every reason" do
      described_class.cancellation_reason_labels.each do |value, label|
        expect(label).not_to include("translation missing"), "missing label for #{value}"
      end
    end

    it "labels a blank reason as an empty string" do
      expect(subscription.cancellation_reason_label).to eq("")
    end
  end

  describe "#subscription_type_label" do
    it "translates the type" do
      subscription.subscription_type = "buchhaendler_abo"
      expect(subscription.subscription_type_label).to eq("Buchhändler-Abo")
    end
  end

  describe ".list" do
    it "orders by start_date descending" do
      person = Fabricate(:magazine_subscriber)
      old = Fabricate(:magazine_subscription, person: person, start_date: Date.new(2024, 1, 1))
      recent = Fabricate(:magazine_subscription, person: person, start_date: Date.new(2026, 1, 1))

      expect(person.magazine_subscriptions.list).to eq([recent, old])
    end
  end

  describe ".active" do
    let(:person) { Fabricate(:magazine_subscriber) }
    let(:today) { Date.new(2026, 6, 15) }

    def subscription(start_date, end_date = nil)
      Fabricate(:magazine_subscription, person:, start_date:, end_date:,
        cancellation_reason: end_date && "kint")
    end

    it "includes running subscriptions and excludes future or ended ones" do
      open_ended = subscription(today - 1.year)
      ending_today = subscription(today - 1.year, today)
      starting_today = subscription(today)
      subscription(today + 1.day)
      subscription(today - 1.year, today - 1.day)

      expect(described_class.active(today))
        .to contain_exactly(open_ended, ending_today, starting_today)
    end
  end

  describe ".active_on / #active_on?" do
    let(:date) { Date.new(2026, 9, 23) }

    # the export filters preloaded records in Ruby while the report filters in SQL,
    # so the two rules have to stay in step
    it "agree for every start/end combination around the date" do
      [nil, date - 1.day, date, date + 1.day].each do |end_date|
        [date - 1.day, date, date + 1.day].each do |start_date|
          actual_end_date = end_date && [end_date, start_date].max
          record = Fabricate(:magazine_subscription, start_date: start_date,
            end_date: actual_end_date, cancellation_reason: end_date && "kint")

          expect(described_class.active_on(date).exists?(record.id))
            .to eq(record.active_on?(date)),
              "start #{start_date}, end #{record.end_date.inspect}"
        end
      end
    end
  end

  describe "#to_s" do
    it "combines type label and start date" do
      subscription.start_date = Date.new(2026, 5, 1)
      expect(subscription.to_s).to eq("Abo, 01.05.2026")
    end
  end

  describe "#next_period_start" do
    before do
      subscription.start_date = Date.new(2024, 5, 1)
      subscription.first_invoice_manual = true
    end

    it "returns the anniversary later this year" do
      expect(subscription.next_period_start(Date.new(2026, 3, 1))).to eq(Date.new(2026, 5, 1))
    end

    it "returns the anniversary of next year once this year's has passed" do
      expect(subscription.next_period_start(Date.new(2026, 5, 2))).to eq(Date.new(2027, 5, 1))
    end

    it "returns the anniversary on its day" do
      expect(subscription.next_period_start(Date.new(2026, 5, 1))).to eq(Date.new(2026, 5, 1))
    end

    it "never returns the start of the first period if its invoice was created manually" do
      expect(subscription.next_period_start(Date.new(2024, 3, 1))).to eq(Date.new(2025, 5, 1))
      expect(subscription.next_period_start(Date.new(2024, 5, 1))).to eq(Date.new(2025, 5, 1))
    end

    context "if the first invoice was not created manually" do
      before { subscription.first_invoice_manual = false }

      def invoice(period_start, state)
        subscription.external_invoices.build(period_start:, state:)
      end

      it "returns the start of the first period before it starts" do
        expect(subscription.next_period_start(Date.new(2024, 3, 1))).to eq(Date.new(2024, 5, 1))
      end

      it "returns the start of the first period while it is running" do
        expect(subscription.next_period_start(Date.new(2024, 5, 1))).to eq(Date.new(2024, 5, 1))
        expect(subscription.next_period_start(Date.new(2025, 4, 30))).to eq(Date.new(2024, 5, 1))
      end

      it "returns the start of the first period while its invoice is a draft" do
        invoice(Date.new(2024, 5, 1), :draft)
        expect(subscription.next_period_start(Date.new(2024, 3, 1))).to eq(Date.new(2024, 5, 1))
      end

      it "returns the next anniversary once the first period is invoiced" do
        invoice(Date.new(2024, 5, 1), :open)
        expect(subscription.next_period_start(Date.new(2024, 3, 1))).to eq(Date.new(2025, 5, 1))
        expect(subscription.next_period_start(Date.new(2024, 6, 1))).to eq(Date.new(2025, 5, 1))
      end

      it "returns the anniversaries after the first period" do
        expect(subscription.next_period_start(Date.new(2025, 5, 1))).to eq(Date.new(2025, 5, 1))
        expect(subscription.next_period_start(Date.new(2026, 3, 1))).to eq(Date.new(2026, 5, 1))
      end
    end
  end

  describe "ending a subscription" do
    let(:subscription) do
      Fabricate(:magazine_subscription, start_date: Date.new(2025, 5, 1))
    end

    def invoice(period_start, state, abacus_sales_order_key = nil)
      ExternalInvoice::Magazine.create!(person: subscription.person, link: subscription,
        period_start:, state:, abacus_sales_order_key:)
    end

    it "cancels the invoices of later periods" do
      payed = invoice(Date.new(2026, 5, 1), :payed, 41)
      open = invoice(Date.new(2027, 5, 1), :open, 42)
      draft = invoice(Date.new(2028, 5, 1), :draft)

      expect do
        subscription.update!(end_date: Date.new(2027, 4, 30), cancellation_reason: "kint")
      end.to change { Delayed::Job.count }.by(1)

      expect(payed.reload).to be_payed
      expect(open.reload).to be_cancelled
      expect(draft.reload).to be_cancelled
      expect(subscription.reload.cancellation_reason).to eq("kint")
    end

    it "keeps the invoices when the end date is removed again" do
      subscription.update!(end_date: Date.new(2026, 4, 30), cancellation_reason: "kint")
      open = invoice(Date.new(2026, 5, 1), :open, 42)

      expect do
        subscription.update!(end_date: nil, cancellation_reason: nil)
      end.not_to change { Delayed::Job.count }

      expect(open.reload).to be_open
    end

    it "keeps the invoice of the period that is still running" do
      open = invoice(Date.new(2026, 5, 1), :open, 42)

      subscription.update!(end_date: Date.new(2026, 8, 31), cancellation_reason: "kint")

      expect(open.reload).to be_open
    end
  end
end

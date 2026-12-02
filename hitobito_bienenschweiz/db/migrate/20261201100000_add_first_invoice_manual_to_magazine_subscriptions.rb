# frozen_string_literal: true

#  Copyright (c) 2012-2026, BienenSchweiz. This file is part of
#  hitobito_bienenschweiz and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/renuo/bienenschweiz-hitobito/tree/develop/hitobito_bienenschweiz.

class AddFirstInvoiceManualToMagazineSubscriptions < ActiveRecord::Migration[8.0]
  def up
    add_column :magazine_subscriptions, :first_invoice_manual, :boolean,
      default: false, null: false

    # Until now, the first period of every subscription was assumed to be invoiced
    # manually (by the shop). Keep that for the existing subscriptions.
    execute "UPDATE magazine_subscriptions SET first_invoice_manual = TRUE"
  end

  def down
    remove_column :magazine_subscriptions, :first_invoice_manual
  end
end

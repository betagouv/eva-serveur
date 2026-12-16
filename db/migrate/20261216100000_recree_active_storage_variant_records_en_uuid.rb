# La table, créée en 2021 avec des identifiants bigint, n'a jamais pu recevoir d'enregistrement :
# les blobs et les pièces jointes sont identifiés par des uuid.
class RecreeActiveStorageVariantRecordsEnUuid < ActiveRecord::Migration[8.0]
  def up
    if select_value("SELECT COUNT(*) FROM active_storage_variant_records").to_i.positive?
      raise "active_storage_variant_records n'est pas vide : migration à revoir"
    end

    drop_table :active_storage_variant_records

    create_table :active_storage_variant_records, id: :uuid do |t|
      t.belongs_to :blob, null: false, index: false, type: :uuid
      t.string :variation_digest, null: false

      t.index %i[blob_id variation_digest],
              name: "index_active_storage_variant_records_uniqueness", unique: true
      t.foreign_key :active_storage_blobs, column: :blob_id
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end

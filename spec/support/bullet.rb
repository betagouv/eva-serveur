# Seul cdn_for en production lit les enregistrements de variantes : hors production, url_for s'en
# passe et Bullet jugerait leur préchargement inutile
Bullet.add_safelist type: :unused_eager_loading, class_name: 'ActiveStorage::Blob',
                    association: :variant_records

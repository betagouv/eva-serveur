require Rails.root.join("lib/rake_logger")

namespace :stockage do
  desc "Liste les fichiers du bucket sans blob ; les supprime avec SUPPRIME=1"
  task supprime_orphelins: :environment do
    logger = RakeLogger.logger
    nettoyage = NettoyageStockage.new

    nettoyage.inventaire.each do |categorie, totaux|
      logger.info("#{categorie} : #{totaux[:nombre]} objets, " \
                  "#{(totaux[:octets] / 1.megabyte.to_f).round(1)} Mo")
    end
    next unless ENV["SUPPRIME"] == "1"

    logger.info("#{nettoyage.supprime_orphelins} objets supprimés")
  end
end

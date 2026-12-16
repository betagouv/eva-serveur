module TypographieHelper
  def insecables_autour_des_guillemets(texte)
    texte.gsub(/«[[:space:]]*/, "« ").gsub(/[[:space:]]*»/, " »")
  end
end

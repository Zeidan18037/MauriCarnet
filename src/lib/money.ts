export interface LigneMontant {
  quantite: number;
  prixUnitaire: number;
}

function validerMontant(valeur: number, message: string): void {
  if (!Number.isFinite(valeur)) throw new Error(message);
}

function enCentimes(valeur: number): number {
  return Math.round((valeur + Number.EPSILON) * 100);
}

function depuisCentimes(valeur: number): number {
  return valeur / 100;
}

export function calculerTotalLigne(quantite: number, prixUnitaire: number): number {
  validerMontant(quantite, "Quantité invalide");
  validerMontant(prixUnitaire, "Prix invalide");
  if (quantite <= 0) throw new Error("Quantité invalide");
  if (prixUnitaire < 0) throw new Error("Prix invalide");
  return depuisCentimes(enCentimes(quantite * prixUnitaire));
}

export function calculerTotalVente(lignes: readonly LigneMontant[]): number {
  const centimes = lignes.reduce(
    (total, ligne) => total + enCentimes(calculerTotalLigne(ligne.quantite, ligne.prixUnitaire)),
    0
  );
  return depuisCentimes(centimes);
}

export function repartirPaiementComptant(
  total: number,
  montantRecu: number
): { applique: number; monnaie: number } {
  validerMontant(total, "Montant invalide");
  validerMontant(montantRecu, "Montant invalide");
  if (total < 0 || montantRecu < 0) throw new Error("Montant invalide");

  const totalCentimes = enCentimes(total);
  const recuCentimes = enCentimes(montantRecu);
  return {
    applique: depuisCentimes(Math.min(totalCentimes, recuCentimes)),
    monnaie: depuisCentimes(Math.max(0, recuCentimes - totalCentimes)),
  };
}

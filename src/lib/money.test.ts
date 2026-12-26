import { describe, expect, it } from "vitest";
import {
  calculerTotalLigne,
  calculerTotalVente,
  repartirPaiementComptant,
} from "./money";

describe("calculs monétaires", () => {
  it("calcule une ligne avec une quantité décimale et arrondit au centime", () => {
    expect(calculerTotalLigne(1.5, 80)).toBe(120);
    expect(calculerTotalLigne(0.333, 100)).toBe(33.3);
  });

  it("additionne les lignes sans accumulation d'erreurs binaires", () => {
    expect(
      calculerTotalVente([
        { quantite: 1, prixUnitaire: 10.1 },
        { quantite: 1, prixUnitaire: 20.2 },
        { quantite: 1, prixUnitaire: 30.3 },
      ])
    ).toBe(60.6);
    expect(calculerTotalVente([])).toBe(0);
  });

  it("refuse les quantités et prix invalides", () => {
    expect(() => calculerTotalLigne(0, 10)).toThrow("Quantité invalide");
    expect(() => calculerTotalLigne(-1, 10)).toThrow("Quantité invalide");
    expect(() => calculerTotalLigne(Number.NaN, 10)).toThrow("Quantité invalide");
    expect(() => calculerTotalLigne(1, -10)).toThrow("Prix invalide");
    expect(() => calculerTotalLigne(1, Number.POSITIVE_INFINITY)).toThrow("Prix invalide");
  });

  it("calcule la monnaie sans créer de dette négative", () => {
    expect(repartirPaiementComptant(120, 200)).toEqual({ applique: 120, monnaie: 80 });
    expect(repartirPaiementComptant(10.1, 20)).toEqual({ applique: 10.1, monnaie: 9.9 });
  });

  it("limite le montant appliqué lorsque le montant reçu est inférieur", () => {
    expect(repartirPaiementComptant(500, 200)).toEqual({ applique: 200, monnaie: 0 });
  });

  it("refuse les montants de paiement invalides", () => {
    expect(() => repartirPaiementComptant(-1, 10)).toThrow("Montant invalide");
    expect(() => repartirPaiementComptant(10, -1)).toThrow("Montant invalide");
    expect(() => repartirPaiementComptant(10, Number.NaN)).toThrow("Montant invalide");
  });
});

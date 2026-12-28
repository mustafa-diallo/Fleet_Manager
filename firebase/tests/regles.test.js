// Vérifie les règles Firestore dans l'émulateur : npm install && npm test
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, doc, getDoc, getDocs, orderBy, query, runTransaction, serverTimestamp,
  setDoc, updateDoc, where, writeBatch,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-fleet',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8') },
  });
});
after(() => env.cleanup());

const profil = (uid, role, actif = 1) => ({
  id: uid, uid_distant: uid, email: `${uid}@flotte.sn`, role, actif, version: 1,
});
const bon = (extra = {}) => ({
  id: 'b1', numero_norm: 'BC20260142', conducteur_uid: 'awa', auteur_id: 'awa',
  statut: 'en_attente', litres: 85, prix_unitaire: 755, montant: 64175,
  demo: 0, version: 1, ...extra,
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    await setDoc(doc(db, 'users/awa'), profil('awa', 'conducteur'));
    await setDoc(doc(db, 'users/moussa'), profil('moussa', 'conducteur'));
    await setDoc(doc(db, 'users/chef'), profil('chef', 'gestionnaire'));
    await setDoc(doc(db, 'users/admin'), profil('admin', 'administrateur'));
    await setDoc(doc(db, 'users/bloque'), profil('bloque', 'gestionnaire', 0));
    await setDoc(doc(db, 'bons_carburant/b1'), bon());
  });
});

const base = (uid) =>
  env.authenticatedContext(uid, { email: `${uid}@flotte.sn` }).firestore();
const b1 = (uid) => doc(base(uid), 'bons_carburant/b1');

test('sans connexion, rien n’est accessible', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, 'stations/s1')));
  await assertFails(getDoc(doc(db, 'bons_carburant/b1')));
});

test('l’inscription impose le rôle conducteur', async () => {
  await assertSucceeds(setDoc(doc(base('fatou'), 'users/fatou'), profil('fatou', 'conducteur')));
  await assertFails(setDoc(doc(base('omar'), 'users/omar'), profil('omar', 'administrateur')));
});

test('personne ne change son propre rôle', async () => {
  await assertFails(updateDoc(doc(base('awa'), 'users/awa'), { role: 'gestionnaire', version: 2 }));
  await assertFails(updateDoc(doc(base('admin'), 'users/admin'), { role: 'conducteur', version: 2 }));
  await assertSucceeds(updateDoc(doc(base('awa'), 'users/awa'), { nom: 'Diallo', version: 2 }));
});

test('seul l’administrateur attribue les rôles', async () => {
  await assertFails(updateDoc(doc(base('chef'), 'users/awa'), { role: 'gestionnaire', version: 2 }));
  await assertSucceeds(updateDoc(doc(base('admin'), 'users/awa'), { role: 'gestionnaire', version: 2 }));
});

test('un conducteur ne lit que ses bons', async () => {
  await assertSucceeds(getDoc(b1('awa')));
  await assertFails(getDoc(b1('moussa')));
  await assertSucceeds(getDoc(b1('chef')));
  const bons = collection(base('awa'), 'bons_carburant');
  await assertSucceeds(getDocs(query(bons, where('conducteur_uid', '==', 'awa'))));
  await assertFails(getDocs(bons));
});

test('un conducteur ne saisit qu’à son nom et ne valide pas', async () => {
  const db = base('moussa');
  const sien = bon({ id: 'b2', conducteur_uid: 'moussa', auteur_id: 'moussa' });
  await assertSucceeds(getDoc(doc(db, 'bons_carburant/b2')));
  await assertSucceeds(setDoc(doc(db, 'bons_carburant/b2'), sien));
  await assertFails(setDoc(doc(db, 'bons_carburant/b3'), bon({ id: 'b3' })));
  await assertFails(setDoc(doc(db, 'bons_carburant/b4'), { ...sien, id: 'b4', statut: 'valide' }));
  await assertFails(updateDoc(b1('awa'), { statut: 'valide', version: 2 }));
});

test('un gestionnaire décide, sauf pour ses propres bons', async () => {
  await assertSucceeds(updateDoc(b1('chef'), { statut: 'valide', version: 2 }));
  await assertSucceeds(
    setDoc(doc(base('chef'), 'bons_carburant/b5'), bon({ id: 'b5', auteur_id: 'chef' })),
  );
  await assertFails(
    updateDoc(doc(base('chef'), 'bons_carburant/b5'), { statut: 'valide', version: 2 }),
  );
});

test('un bon validé est verrouillé', async () => {
  await assertSucceeds(updateDoc(b1('chef'), { statut: 'valide', version: 2 }));
  await assertFails(updateDoc(b1('chef'), { montant: 1, version: 3 }));
  await assertFails(updateDoc(b1('awa'), { montant: 1, version: 3 }));
});

test('un bon rejeté peut être corrigé par son conducteur', async () => {
  await assertSucceeds(updateDoc(b1('chef'), { statut: 'rejete', version: 2 }));
  await assertSucceeds(updateDoc(b1('awa'), { statut: 'en_attente', kilometrage: 5, version: 3 }));
});

test('les référentiels sont réservés à la gestion', async () => {
  await assertFails(setDoc(doc(base('awa'), 'vehicules/v1'), { id: 'v1' }));
  await assertSucceeds(setDoc(doc(base('chef'), 'vehicules/v1'), { id: 'v1' }));
  await assertSucceeds(getDoc(doc(base('awa'), 'vehicules/v1')));
});

test('un compte désactivé perd tous ses droits', async () => {
  await assertFails(getDoc(b1('bloque')));
  await assertFails(setDoc(doc(base('bloque'), 'vehicules/v1'), { id: 'v1' }));
});

test('un numéro réservé ne peut pas être repris', async () => {
  const cle = (uid) => doc(base(uid), 'cles_uniques/bon_BC1');
  await assertSucceeds(setDoc(cle('awa'), { ligne_id: 'b1', conducteur_uid: 'awa' }));
  await assertFails(setDoc(cle('moussa'), { ligne_id: 'b2', conducteur_uid: 'moussa' }));
});

test('l’historique ne se modifie pas', async () => {
  const trace = { id: 'h1', auteur_id: 'awa', conducteur_uid: 'awa' };
  const h1 = doc(base('awa'), 'historique_validations/h1');
  await assertSucceeds(setDoc(h1, trace));
  await assertFails(updateDoc(h1, { commentaire: 'x' }));
});

test('l’inscription complète passe en un seul lot', async () => {
  const db = env.authenticatedContext('fatou', { email: 'fatou@flotte.sn' }).firestore();
  const lot = writeBatch(db);
  lot.set(doc(db, 'users/fatou'), {
    ...profil('fatou', 'conducteur'), nom: 'Ba', prenom: 'Fatou', maj_serveur: serverTimestamp(),
  });
  lot.set(doc(db, 'conducteurs/fatou'), {
    id: 'fatou', user_id: 'fatou', conducteur_uid: 'fatou', nom: 'Ba', prenom: 'Fatou',
    actif: 1, demo: 0, version: 1, maj_serveur: serverTimestamp(),
  });
  await assertSucceeds(lot.commit());
});

test('un conducteur envoie un bon comme le fait l’application', async () => {
  const db = base('moussa');
  const ref = doc(db, 'bons_carburant/b9');
  const cle = doc(db, 'cles_uniques/bon_BC20260200');
  await assertSucceeds(runTransaction(db, async (t) => {
    await t.get(ref);
    await t.get(cle);
    t.set(ref, {
      ...bon({ id: 'b9', conducteur_uid: 'moussa', auteur_id: 'moussa' }),
      maj_serveur: serverTimestamp(),
    });
    t.set(cle, { ligne_id: 'b9', conducteur_uid: 'moussa' });
  }));
  const miens = query(
    collection(db, 'bons_carburant'),
    where('conducteur_uid', '==', 'moussa'),
    orderBy('maj_serveur'),
  );
  await assertSucceeds(getDocs(miens));
});

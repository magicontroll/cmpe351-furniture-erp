# S1 — Part B2 and B3 (M1 draft)

## B2: source and dependencies

The original relation is legacy_sales(order_no, order_date, customer_no, customer_name, customer_city, customer_phones, rep_id, rep_name, product_code, product_name, list_price, unit_price, quantity, warehouse_code, warehouse_city).

The supplied FDs are:

```text
order_no -> order_date, customer_no, rep_id, warehouse_code
customer_no -> customer_name, customer_city, customer_phones
rep_id -> rep_name
product_code -> product_name, list_price
warehouse_code -> warehouse_city
order_no, product_code -> unit_price, quantity
```

The analysis uses only these dependencies; names and telephone numbers are not assumed unique.

## 1NF and telephone values

customer_phones contains a list, such as two comma-separated numbers, so its intended telephone values are not atomic. Extract CustomerPhone(customer_no, phone), PK(customer_no, phone), and remove customer_phones from the sales relation. Keep CustomerPhone as a child of Customer, including customers with no phones. Trim numbers and reject repeated identical numbers for one customer. Number order is not meaningful in this model.

Call the remaining atomic relation R. Do not simply duplicate each sale for each phone and still claim that (order_no, product_code) is a key: in that flattened representation it is not. If a phone-expanded relation is used, the key is (order_no, product_code, phone), and phone must not be treated as functionally dependent on customer_no. We normalize R and retain the separate phone relation instead.

## Candidate keys using closures

Let O=order_no and P=product_code. Neither occurs on any supplied FD right-hand side, so every key of R must contain both.

- O+ = {order_no, order_date, customer_no, rep_id, warehouse_code, customer_name, customer_city, rep_name, warehouse_city}.
- P+ = {product_code, product_name, list_price}.
- (OP)+ initially contains O and P; O adds its order attributes and their customer/rep/warehouse descriptions; P adds product_name/list_price; OP adds unit_price/quantity. The closure is every attribute of R.

Neither O nor P alone is a key. Therefore OP is the only candidate key under the supplied FDs. CustomerPhone has the composite key (customer_no, phone); neither attribute alone determines the other.

## 2NF

R violates 2NF because O determines order_date/customer_no/rep_id/warehouse_code and P determines product_name/list_price, each a proper subset of the key OP determining non-prime attributes. The implied dependencies from O to customer_name, customer_city, rep_name and warehouse_city are also partial dependencies and must leave the line relation.

```text
Order2(order_no PK, order_date, customer_no, customer_name,
       customer_city, rep_id, rep_name, warehouse_code, warehouse_city)
Product(product_code PK, product_name, list_price)
SalesLine(order_no PK/FK, product_code PK/FK, unit_price, quantity)
CustomerPhone(customer_no PK/FK, phone PK)
```

Order2 and Product have single-attribute keys. SalesLine's non-key attributes depend on its whole composite key. Order2 still contains transitive dependencies.

## 3NF

In Order2, customer_no -> customer_name, customer_city; rep_id -> rep_name; warehouse_code -> warehouse_city violate 3NF: these determinants are not superkeys and their dependent attributes are not prime. Extract:

```text
Customer(customer_no PK, customer_name, customer_city)
SalesRep(rep_id PK, rep_name)
Warehouse(warehouse_code PK, warehouse_city)
SalesOrder(order_no PK, order_date, customer_no FK, rep_id FK, warehouse_code FK)
Product(product_code PK, product_name, list_price)
SalesLine(order_no PK/FK, product_code PK/FK, unit_price, quantity)
CustomerPhone(customer_no PK/FK, phone PK)
```

## BCNF and dependency preservation

Every non-trivial projected FD has a candidate key as determinant: customer_no in Customer, rep_id in SalesRep, warehouse_code in Warehouse, order_no in SalesOrder, product_code in Product, and (order_no, product_code) in SalesLine. CustomerPhone has no supplied non-trivial FDs. All seven relations are in BCNF under these dependencies; no further split is required after 3NF.

Every supplied atomic FD is enforced in one final relation. The original list-valued customer_no -> customer_phones means one set of phones per customer; it is represented by the CustomerPhone child relation, not by the false FD customer_no -> phone. A set can be aggregated deterministically to reconstruct the original list representation. Formatting and duplicate list tokens are intentionally not preserved as business information.

## Lossless decomposition

First split R into Product and the remaining attributes: common product_code determines all of Product, so the split is lossless. Next split Order2 from SalesLine: common order_no determines Order2. Finally split Customer, SalesRep and Warehouse out of Order2: each common determinant (customer_no, rep_id, warehouse_code) is the key of its extracted relation. Each binary split satisfies the lossless criterion X -> one of the two components; their sequence is lossless.

Phones are a separate multivalued component. To reconstruct the original source rows, aggregate each customer's phone relation into one list and LEFT JOIN it to the atomic reconstruction. LEFT JOIN preserves customers with zero phones; joining unaggregated phones would multiply line rows.

The accompanying sql/normalization_check.sql reconstructs a deliberately small source containing repeated products across different orders, customers with two/one/zero phones, old prices differing from current prices, and multiple lines. It uses EXCEPT ALL in both directions, both for atomic sales rows and reconstructed phone lists. An empty difference is the expected result. This sample check illustrates the proof; it does not replace the general FD argument. See VALIDATION.md for actual execution status.

## Extra question: list_price versus unit_price

list_price is the current catalog price of a product; unit_price is the agreed price on a past sale. Product price changes must not change sales history (BR4). Store both: product_code -> list_price in the current Product table, and (order_no, product_code) -> unit_price in the legacy line model. In the application, the line key is (sales_order_id, line_no), with unit_price as its snapshot attribute. A discount may make these prices different even at the time of sale.

## B3: buyer_assignment

Let M=material_code, S=supplier_no and B=buyer_id. The business statement gives MS -> B and B -> S. No dependency S -> B is assumed: one supplier may have several buyers responsible for different materials.

- (MS)+ = {M,S,B}.
- (MB)+ = {M,B,S} because B -> S.
- M+={M}, S+={S}, B+={B,S}; none is a key.
- M is absent from all FD right-hand sides and must occur in every key. The only minimal ways to add the remaining information are MS and MB. These are all candidate keys.

All three attributes are prime: each appears in a candidate key. MS -> B has a superkey determinant; B -> S has a prime dependent. Thus the relation satisfies 3NF. It violates BCNF because B is not a superkey but B -> S is non-trivial.

Decompose into BuyerSupplier(B PK, S) and MaterialBuyer(M PK, B PK/FK). The common attribute B determines BuyerSupplier, so the decomposition is lossless. BuyerSupplier is BCNF under B -> S; MaterialBuyer has no supplied non-trivial FDs and is BCNF.

The dependency MS -> B is not preserved. Counterexample: BuyerSupplier contains (b1,s1),(b2,s1); MaterialBuyer contains (m1,b1),(m1,b2). Each local relation satisfies its constraints, but their join assigns two buyers to (m1,s1).

In an implementation that uses this split, route assignment inserts, updates and buyer/supplier reassignment through a procedure. Serialize assignment changes with a shared locking protocol, check the joined (material,supplier) uniqueness, and forbid bypass writes. For example, a guard row per supplier can be locked before any affected assignment change; reassignment locks both suppliers in sorted order. A simple trigger query without serialization is insufficient. Alternatively, retain the original 3NF relation with UNIQUE(M,S), UNIQUE(M,B), and separately enforce B -> S; explain the deliberate normalization tradeoff. For this exercise, the BCNF split and lost dependency are the submitted answer.

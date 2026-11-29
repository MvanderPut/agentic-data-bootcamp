# Challenge 03: Lab 03 - Zava lakehouse

**[Home](../Readme.md)** - [Previous Challenge](challenge-02.md) - [Next Challenge](challenge-04.md)

## Goal

Build a Microsoft Fabric lakehouse with Copilot as your agent: land immutable source files in
Bronze, keep dated customer versions in Silver (SCD2), link each sale to the customer version valid
at purchase in Gold, and serve checked results with materialized lake views, without rewriting
history.

## When it runs

During its session, while your organizers have your F2 capacity active. You need the tools from
Lab 01. Lab 03 uses the same workspace as Labs 02 and 04 and creates only its own items
(`lh_bootcamp`, `nb_bootcamp_*`, `pl_bootcamp_build`).

## Actions

Download and extract the Student ZIP, then open the [lab overview](../labs/03-zava-lakehouse/Readme.md)
at `labs/03-zava-lakehouse/Readme.md`
([online](https://github.com/Natethebuilder/agentic-data-bootcamp/blob/main/labs/03-zava-lakehouse/Readme.md))
and start Copilot **in that lab folder**. Work through its challenges in order:

1. [Pre-work](../labs/03-zava-lakehouse/labs/bootcamp/pre-work.md): tools, sign-in and read-only checks
2. [Lab 1: create the lakehouse and Bronze](../labs/03-zava-lakehouse/challenges/challenge-01.md)
3. [Lab 2: Silver from the Bronze change feed](../labs/03-zava-lakehouse/challenges/challenge-02.md)
4. [Lab 3: Gold from the Silver change feed](../labs/03-zava-lakehouse/challenges/challenge-03.md)
5. [Lab 4: materialized lake views and the change batch](../labs/03-zava-lakehouse/challenges/challenge-04.md)
6. [Finish](../labs/03-zava-lakehouse/challenges/finish.md), then optionally Labs 5 and 6

## Success criteria

* Every fixed check prints `PASS`: Bronze counts 6/4/2/7/9; Gold 9 facts, 16 units, 516.73 net.
* After the change batch, Chloe's current profile is Amsterdam / Premium while order O1003 still
  points to Utrecht / Plus.

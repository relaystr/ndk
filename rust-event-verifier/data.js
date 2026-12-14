window.BENCHMARK_DATA = {
  "lastUpdate": 1797260729219,
  "repoUrl": "https://github.com/relaystr/ndk",
  "entries": {
    "Rust event verifier": [
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "5a620249c0e7c066bd73d759e1ec9099957c7dd0",
          "message": "Merge pull request #767 from relaystr/fix/rust-event-verifier-memory\n\nperf: improve rust verifier memory usage",
          "timestamp": "2026-09-13T11:34:36+02:00",
          "tree_id": "7ac48e2a8b61bb09305a141c42db67accd1dd9d2",
          "url": "https://github.com/relaystr/ndk/commit/5a620249c0e7c066bd73d759e1ec9099957c7dd0"
        },
        "date": 1789292246441,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45412.8,
            "range": "45224-52072",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1568562,
            "range": "1554152-1581440",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "615c767b26efb704a9bb27ffccb3d390d2a0f252",
          "message": "Merge pull request #821 from relaystr/release-34749758580\n\nchore(prerelease): publish ndk 0.10.0-dev.3",
          "timestamp": "2026-09-13T12:06:44+02:00",
          "tree_id": "1c702bcc7b89cdd108235be539b72cd320ae6e00",
          "url": "https://github.com/relaystr/ndk/commit/615c767b26efb704a9bb27ffccb3d390d2a0f252"
        },
        "date": 1789294096565,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28174,
            "range": "28123-30525",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 894126,
            "range": "892748-896068",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "bead35ac40b72e52293a0b286a90ac847046e3d1",
          "message": "Merge pull request #824 from relaystr/fix/ndk-flutter-file-picker-12\n\nfix(flutter): support file_picker 12",
          "timestamp": "2026-09-13T13:40:20+02:00",
          "tree_id": "3d5e0d092297aca13aeb4e7f3bffb25afef1e3b4",
          "url": "https://github.com/relaystr/ndk/commit/bead35ac40b72e52293a0b286a90ac847046e3d1"
        },
        "date": 1789299743362,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 39637.6,
            "range": "38807-44892",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1489924,
            "range": "1461398-1552876",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "887105635d03a86e5b7f1f50a1f00f0364b75bcc",
          "message": "fix release version in PR title",
          "timestamp": "2026-09-13T16:11:35+02:00",
          "tree_id": "2871e7578fdae3caab42f8e3f2550fc5d3446048",
          "url": "https://github.com/relaystr/ndk/commit/887105635d03a86e5b7f1f50a1f00f0364b75bcc"
        },
        "date": 1789308808934,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 51350.4,
            "range": "51176-57293",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1704700,
            "range": "1702514-1709348",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "119a3d2ceb1405b3c16f0cee6ed536355042e00e",
          "message": "Merge pull request #813 from relaystr/chore/remove-brb-io-connect-guard\n\nchore: stop refusing connections to brb.io",
          "timestamp": "2026-09-13T16:19:12+02:00",
          "tree_id": "4feade5645ac98d8e993b8ec9d2c398324148395",
          "url": "https://github.com/relaystr/ndk/commit/119a3d2ceb1405b3c16f0cee6ed536355042e00e"
        },
        "date": 1789309255460,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 52254,
            "range": "51554-66394",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1686910,
            "range": "1659220-1737796",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "775e3ed2e0e699ed802945a60e22ae33660724f0",
          "message": "Merge pull request #826 from relaystr/release-34762315873\n\nchore(prerelease): publish ndk_flutter 0.10.0-dev.4",
          "timestamp": "2026-09-13T16:34:00+02:00",
          "tree_id": "0cb4ccb2417945a942d1d0f62ac79a38b4e113c5",
          "url": "https://github.com/relaystr/ndk/commit/775e3ed2e0e699ed802945a60e22ae33660724f0"
        },
        "date": 1789310171797,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 44921.8,
            "range": "44584-47209",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1546486,
            "range": "1535668-1594200",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "2359d1c844aa3738271f9457ac983ee0ee386675",
          "message": "Merge pull request #823 from relaystr/frnandu/feat-add-websocket-compression-opt-out-for-lower\n\nfeat: add websocket compression opt out",
          "timestamp": "2026-09-14T11:57:10+02:00",
          "tree_id": "4bbe53a453d1d09eddcb73e0d0cea76d83c38fa8",
          "url": "https://github.com/relaystr/ndk/commit/2359d1c844aa3738271f9457ac983ee0ee386675"
        },
        "date": 1789379950279,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 34738.4,
            "range": "34442-38632",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1283954,
            "range": "1242574-1311640",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "4ca6ec551645f5689ee52946041710bb67b89049",
          "message": "Merge branch fix/wallet-i18n",
          "timestamp": "2026-09-14T14:01:08+02:00",
          "tree_id": "d563351307452f1e3a8efcf789cdcff15d52c1bf",
          "url": "https://github.com/relaystr/ndk/commit/4ca6ec551645f5689ee52946041710bb67b89049"
        },
        "date": 1789387481101,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 34282.4,
            "range": "33848-37067",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1322138,
            "range": "1288400-1366070",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "fa02d19a7d361f06f00cf542f9f2f9fd85cb09df",
          "message": "add bip321 to nwc pay example",
          "timestamp": "2026-09-14T23:29:51+02:00",
          "tree_id": "e191de05c5d014d9a472ff57f101cf046198f976",
          "url": "https://github.com/relaystr/ndk/commit/fa02d19a7d361f06f00cf542f9f2f9fd85cb09df"
        },
        "date": 1789421513228,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 52175.6,
            "range": "51951-57451",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1702416,
            "range": "1693098-1728728",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "bf8eca5f022d279bf02f9e1559a8ef18248d9ad1",
          "message": "exclude pre-releases to publish docs and sample-app",
          "timestamp": "2026-09-15T16:39:37+02:00",
          "tree_id": "97f302cfc372407a2f374f6d81f3647aae6e9994",
          "url": "https://github.com/relaystr/ndk/commit/bf8eca5f022d279bf02f9e1559a8ef18248d9ad1"
        },
        "date": 1789483299974,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46892,
            "range": "46803-53247",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1531906,
            "range": "1520272-1581958",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "83db992571af5a97cb4a15040fe93c1eae719478",
          "message": "Merge pull request #803 from relaystr/feat/nip-82-applications-releases-zapstore-support\n\nfeat: nip-82 applications releases zapstore support",
          "timestamp": "2026-09-16T22:47:24+02:00",
          "tree_id": "778552d4fa27e27bba0566964e29b659681a6ac4",
          "url": "https://github.com/relaystr/ndk/commit/83db992571af5a97cb4a15040fe93c1eae719478"
        },
        "date": 1789591756594,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 50413,
            "range": "50324-56229",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1740934,
            "range": "1725232-1764168",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "daa5b3caaaa9f8a8b743f40ac1d8e0d45b55f91c",
          "message": "Merge pull request #830 from relaystr/release-35148662800\n\nchore(prerelease): publish ndk_drift 0.1.1-dev.16, ndk 0.10.0-dev.4, ndk_flutter 0.10.0-dev.5, ndk_objectbox 0.2.12-dev.13",
          "timestamp": "2026-09-16T23:28:50+02:00",
          "tree_id": "933d9dd1825c59b07a5b798133b1cf143c6c8b5a",
          "url": "https://github.com/relaystr/ndk/commit/daa5b3caaaa9f8a8b743f40ac1d8e0d45b55f91c"
        },
        "date": 1789594239945,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45007,
            "range": "44837-48085",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1640220,
            "range": "1629170-1670352",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "2325f3f0105fcf8142adb9cd536ea1b1f73d5811",
          "message": "Merge pull request #818 from relaystr/1-leo/cashu-mint-quote-lock-key-is-random-and-unrecove\n\nfeat: deterministic cashu quote key",
          "timestamp": "2026-09-17T15:33:58+02:00",
          "tree_id": "5f454c45aed7ed1cd12ff97cfd8c46ec09744845",
          "url": "https://github.com/relaystr/ndk/commit/2325f3f0105fcf8142adb9cd536ea1b1f73d5811"
        },
        "date": 1789652149816,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 43159.2,
            "range": "42988-45931",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1646216,
            "range": "1634268-1661170",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "3fb319dae79ba90712c2abd9a4192974ab309297",
          "message": "Merge pull request #805 from relaystr/feat/relay-auth-broadcast\n\nfeat: let a broadcast say which identity it may be attributed to",
          "timestamp": "2026-09-19T13:36:28+02:00",
          "tree_id": "1aa592944be4d6fb4d7c8df11b13d232c6e82b76",
          "url": "https://github.com/relaystr/ndk/commit/3fb319dae79ba90712c2abd9a4192974ab309297"
        },
        "date": 1789817890839,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 39828.4,
            "range": "39655-42169",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1317984,
            "range": "1316192-1320282",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "8f748b225bef7a2054f7c8fbe8ccdb8c57ceb727",
          "message": "Merge pull request #835 from relaystr/release-35440576688\n\nchore(prerelease): publish ndk_drift 0.1.1-dev.17, ndk 0.10.0-dev.5, ndk_flutter 0.10.0-dev.6, ndk_objectbox 0.2.12-dev.14",
          "timestamp": "2026-09-19T13:42:05+02:00",
          "tree_id": "47ca7aca4fdda838ded9a7d65824426dc2d28e88",
          "url": "https://github.com/relaystr/ndk/commit/8f748b225bef7a2054f7c8fbe8ccdb8c57ceb727"
        },
        "date": 1789818222082,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28539.6,
            "range": "28506-30929",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 909362,
            "range": "905568-913178",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "6f5491953d349f224dfeb98f8982bce1712fe10e",
          "message": "Merge pull request #836 from relaystr/refactor/rename-relay-auth-to-auth-policy\n\nrefactor: rename RelayAuth to AuthPolicy",
          "timestamp": "2026-09-21T15:09:41+02:00",
          "tree_id": "3e364b67b4fea913cdc105f73868d65e5acc8de3",
          "url": "https://github.com/relaystr/ndk/commit/6f5491953d349f224dfeb98f8982bce1712fe10e"
        },
        "date": 1789996292583,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28189.6,
            "range": "27578-30310",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 826692,
            "range": "808376-845168",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "0c09fbb84f44909b80839147d51d1b5520226e36",
          "message": "cleanup",
          "timestamp": "2026-09-21T20:26:26+02:00",
          "tree_id": "a5c62200a19945bdbd97b961a0e671fa09986127",
          "url": "https://github.com/relaystr/ndk/commit/0c09fbb84f44909b80839147d51d1b5520226e36"
        },
        "date": 1790015297456,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45406.6,
            "range": "45262-48318",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1624556,
            "range": "1614206-1699672",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "907b8f14fa71f8b081b3fe879fed38d4664a6be0",
          "message": "Merge pull request #841 from relaystr/feat/broadcast-retry-delivery-opt-out\n\nfeat: add retryDelivery opt-out to broadcast",
          "timestamp": "2026-09-23T11:08:58+02:00",
          "tree_id": "66e47bf92ce5b28ab785bde2d0c291ee9ecf1c94",
          "url": "https://github.com/relaystr/ndk/commit/907b8f14fa71f8b081b3fe879fed38d4664a6be0"
        },
        "date": 1790154630399,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 26484.6,
            "range": "26349-28974",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 780456,
            "range": "770872-840222",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "8a218c6403957c6c0bd7266aca5dcfde450a1ae9",
          "message": "Merge pull request #839 from relaystr/chore/hooks-version-range\n\nchore(ndk): allow hooks 2.x",
          "timestamp": "2026-09-23T11:13:01+02:00",
          "tree_id": "60c3373f94b5e2e2d628256b26a417fe60715cef",
          "url": "https://github.com/relaystr/ndk/commit/8a218c6403957c6c0bd7266aca5dcfde450a1ae9"
        },
        "date": 1790154899632,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45261,
            "range": "45178-48238",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1603806,
            "range": "1592292-1635992",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "b0a02b4197ec12d5395656ee408c8f85fec3abe6",
          "message": "Merge pull request #848 from relaystr/release-35841620020\n\nchore(prerelease): publish ndk_drift 0.1.1-dev.18, ndk 0.10.0-dev.6, ndk_flutter 0.10.0-dev.7, ndk_objectbox 0.2.12-dev.15",
          "timestamp": "2026-09-23T11:23:57+02:00",
          "tree_id": "07ed67f8c3d65d77e6f453946d1e6849f00f1985",
          "url": "https://github.com/relaystr/ndk/commit/b0a02b4197ec12d5395656ee408c8f85fec3abe6"
        },
        "date": 1790155526168,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 27888,
            "range": "26838-28476",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 850986,
            "range": "811668-860076",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "9e5ae6d5c7f8c840689ed4e7740f9af5cbe50ea9",
          "message": "Merge pull request #840 from relaystr/chore/ndk-sdk-3.9\n\nchore: require Dart SDK 3.9",
          "timestamp": "2026-09-23T13:56:37+02:00",
          "tree_id": "46cb17b6b4facb6354aae5252e89e9d313363fcb",
          "url": "https://github.com/relaystr/ndk/commit/9e5ae6d5c7f8c840689ed4e7740f9af5cbe50ea9"
        },
        "date": 1790164703366,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 51232.2,
            "range": "50963-54522",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1709478,
            "range": "1704672-1743466",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "23c50c25ff5c3da09db10b22cb61ace63f1cff60",
          "message": "Merge pull request #845 from relaystr/feat/auth-policy-blossom\n\nfeat: auth policy blossom",
          "timestamp": "2026-09-25T12:11:04+02:00",
          "tree_id": "3c880685fe94d6472c38c5d0921643dca7b65fa5",
          "url": "https://github.com/relaystr/ndk/commit/23c50c25ff5c3da09db10b22cb61ace63f1cff60"
        },
        "date": 1790331162595,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46970.4,
            "range": "46808-49745",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1591590,
            "range": "1586820-1611198",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "035e51092604d5f428be29910d4709a528b5e85e",
          "message": "Merge pull request #854 from relaystr/release-36122587749\n\nchore(prerelease): publish ndk_drift 0.1.1-dev.19, ndk 0.10.0-dev.7, ndk_flutter 0.10.0-dev.8, ndk_objectbox 0.2.12-dev.16",
          "timestamp": "2026-09-25T14:21:32+02:00",
          "tree_id": "32d23572d7ded014a2ad0965105e474306bc855e",
          "url": "https://github.com/relaystr/ndk/commit/035e51092604d5f428be29910d4709a528b5e85e"
        },
        "date": 1790338995532,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45020.8,
            "range": "44630-50937",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1526416,
            "range": "1509950-1570604",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "c5b20b38edcfe7ca2f6394571f52cff272453b83",
          "message": "Merge pull request #844 from relaystr/fix/nwc-settle-deadline-lookup\n\nfix(nwc): expose hold settle deadline",
          "timestamp": "2026-09-26T14:14:13Z",
          "tree_id": "8982635890a85687f3eba7e50866c563c4027d67",
          "url": "https://github.com/relaystr/ndk/commit/c5b20b38edcfe7ca2f6394571f52cff272453b83"
        },
        "date": 1790432172851,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 39732,
            "range": "39560-41662",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1314686,
            "range": "1312168-1338120",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "b7d6be7812bd2c11f43f044335a85df22fc6ce7c",
          "message": "Merge pull request #856 from relaystr/release-36247819019\n\nchore(prerelease): publish ndk_drift 0.1.1-dev.20, ndk 0.10.0-dev.8, ndk_flutter 0.10.0-dev.9, ndk_objectbox 0.2.12-dev.17",
          "timestamp": "2026-09-26T22:54:30+02:00",
          "tree_id": "db8a28dbca0fa792be2484f6e2b0f1e995751ac7",
          "url": "https://github.com/relaystr/ndk/commit/b7d6be7812bd2c11f43f044335a85df22fc6ce7c"
        },
        "date": 1790456173397,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 40516.4,
            "range": "40366-44512",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1326934,
            "range": "1320256-1379290",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "13872977aacdca14d6c51ffebfbf92a62968f1db",
          "message": "Merge pull request #857 from relaystr/perf/drift-events-indexes\n\nperf: index the drift events table by pub_key, kind and created_at",
          "timestamp": "2026-09-27T20:11:16+02:00",
          "tree_id": "9427d8065a4ca7625f8a466848ccd651fa2ebe79",
          "url": "https://github.com/relaystr/ndk/commit/13872977aacdca14d6c51ffebfbf92a62968f1db"
        },
        "date": 1790532779161,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 42603,
            "range": "42427-44917",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1622256,
            "range": "1609774-1638842",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "2199ee133a7fcbdf5691ec1dd2f75621fe80b546",
          "message": "Merge pull request #859 from relaystr/release-36339713793\n\nchore(prerelease): publish ndk_drift 0.1.1-dev.21",
          "timestamp": "2026-09-28T00:44:27+02:00",
          "tree_id": "e608678fa6d9bfaf6b4ae8a6f5b08b6a75cf3bef",
          "url": "https://github.com/relaystr/ndk/commit/2199ee133a7fcbdf5691ec1dd2f75621fe80b546"
        },
        "date": 1790549184698,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 41232.8,
            "range": "41099-44243",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1537494,
            "range": "1526156-1612420",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "4fac124f351e0e8d791e472526d44f22479ccef0",
          "message": "Merge pull request #855 from relaystr/docs/adr-auth-handler\n\ndocs: reduce the auth handler to a consent check per pubkey and url",
          "timestamp": "2026-09-28T09:39:39+02:00",
          "tree_id": "aaf3112a447b5003fd7465c8c4749924ab345092",
          "url": "https://github.com/relaystr/ndk/commit/4fac124f351e0e8d791e472526d44f22479ccef0"
        },
        "date": 1790581337310,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 40661.8,
            "range": "40029-42870",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1559550,
            "range": "1483738-1596630",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "030a2a11e6e18f5ca6cca8d836a7a8a2a6ac74e9",
          "message": "Merge pull request #849 from relaystr/fix/nip46-slow-relay-delay\n\nfix: don't hold NIP-46 responses until the slowest relay acks",
          "timestamp": "2026-09-28T12:09:41+02:00",
          "tree_id": "a07d322977281542c6e8410ba8a94ece007bacc7",
          "url": "https://github.com/relaystr/ndk/commit/030a2a11e6e18f5ca6cca8d836a7a8a2a6ac74e9"
        },
        "date": 1790590277970,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46387.8,
            "range": "46247-50284",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1631956,
            "range": "1613748-1651348",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "35933be54b695721fe4fcc141176f0b75ab213fa",
          "message": "Merge pull request #861 from relaystr/release-36408017860\n\nchore(prerelease): publish ndk_drift 0.1.1-dev.22, ndk 0.10.0-dev.9, ndk_flutter 0.10.0-dev.10, ndk_objectbox 0.2.12-dev.18",
          "timestamp": "2026-09-28T16:36:55+02:00",
          "tree_id": "29c69950ab58d3752f733d6c0189a6a346a58aab",
          "url": "https://github.com/relaystr/ndk/commit/35933be54b695721fe4fcc141176f0b75ab213fa"
        },
        "date": 1790606322854,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 47306.6,
            "range": "47026-53489",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1509188,
            "range": "1505584-1519742",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "7139dde0478591e8f030dde67bb69ca6438a0018",
          "message": "Merge pull request #863 from relaystr/fix/allow-file-picker-13\n\nfix: allow file_picker 13.x in ndk_flutter",
          "timestamp": "2026-09-29T19:01:17+02:00",
          "tree_id": "b400feb98876fb382e0e5efe0a8c65c971567060",
          "url": "https://github.com/relaystr/ndk/commit/7139dde0478591e8f030dde67bb69ca6438a0018"
        },
        "date": 1790701414897,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46676,
            "range": "46465-50485",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1539836,
            "range": "1533060-1608828",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "0f1f7a7909b49c1ef5ebbb1c9b62d65797929ade",
          "message": "Merge pull request #852 from relaystr/feat/nip46-client-metadata\n\nfeat: send NIP-46 client metadata and requested perms on bunker connect",
          "timestamp": "2026-09-30T15:15:58+02:00",
          "tree_id": "ae9e1fd9764c00088719eb8cb1b8c5cf89441f2f",
          "url": "https://github.com/relaystr/ndk/commit/0f1f7a7909b49c1ef5ebbb1c9b62d65797929ade"
        },
        "date": 1790774262034,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46143.4,
            "range": "45943-52461",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1525388,
            "range": "1520578-1536802",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "c7cbf2ba077d2ef5d6721a5f65044ad385d5aa35",
          "message": "Merge pull request #866 from relaystr/release-36731952147\n\nchore(release): publish ndk_drift 0.1.1, ndk 0.10.0, ndk_flutter 0.10.0, ndk_objectbox 0.2.12",
          "timestamp": "2026-09-30T16:58:45+02:00",
          "tree_id": "8322333f0f4fd0ab234ecd5e7dc16b176dbc6c86",
          "url": "https://github.com/relaystr/ndk/commit/c7cbf2ba077d2ef5d6721a5f65044ad385d5aa35"
        },
        "date": 1790780440038,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28809,
            "range": "28545-32117",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 908814,
            "range": "904350-981962",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "7edb25149882b9c8041cbd0f0549196add28411a",
          "message": "fix sample-app versioning",
          "timestamp": "2026-09-30T17:27:09+02:00",
          "tree_id": "df1077560153705f424cb5d6c3083f25e4fa8f08",
          "url": "https://github.com/relaystr/ndk/commit/7edb25149882b9c8041cbd0f0549196add28411a"
        },
        "date": 1790782130050,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 40407.6,
            "range": "40284-45125",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1323502,
            "range": "1321336-1335846",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "a2bda1c4a4b3d1788dc848f5b0afe8dea52beb87",
          "message": "Merge pull request #867 from relaystr/fix/allow-flutter-secure-storage-11\n\nfix: allow flutter_secure_storage 11",
          "timestamp": "2026-10-01T11:18:24+02:00",
          "tree_id": "21d7642498005281641c1ea5fc2c984332b67c5b",
          "url": "https://github.com/relaystr/ndk/commit/a2bda1c4a4b3d1788dc848f5b0afe8dea52beb87"
        },
        "date": 1790846422088,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46520.6,
            "range": "46408-49497",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1637216,
            "range": "1621722-1668542",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "2d997f565d766fefd002f08a4b6166ef163cabaf",
          "message": "Merge pull request #858 from relaystr/fix/background-battery-usage\n\nfix: reduce background battery usage",
          "timestamp": "2026-10-01T13:26:51+02:00",
          "tree_id": "d06b957c63011cd3339f7338ae88593f0b531b67",
          "url": "https://github.com/relaystr/ndk/commit/2d997f565d766fefd002f08a4b6166ef163cabaf"
        },
        "date": 1790854147514,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 38414.2,
            "range": "38133-44598",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1546008,
            "range": "1535744-1573286",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "b1331f45e3b59f460d5519e4adfe580def6f2423",
          "message": "Merge pull request #870 from relaystr/fix/rust-toolchain-macos-27\n\nfix: bump the rust toolchain to 1.98.1 for macOS 27",
          "timestamp": "2026-10-01T13:41:27+02:00",
          "tree_id": "beed346076bc23b994c22110c24a88120b9b1eef",
          "url": "https://github.com/relaystr/ndk/commit/b1331f45e3b59f460d5519e4adfe580def6f2423"
        },
        "date": 1790854995831,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46272.8,
            "range": "46183-52631",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1675018,
            "range": "1670900-1710166",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "c99cbaf6afa69179db6387b535e2c1a6c010c669",
          "message": "Merge pull request #874 from relaystr/release-36856951284\n\nchore(prerelease): publish ndk_drift 0.2.0-dev.0, ndk 0.10.0-dev.0+1, ndk_flutter 0.10.0-dev.0+1, ndk_objectbox 0.3.0-dev.0",
          "timestamp": "2026-10-01T14:08:35+02:00",
          "tree_id": "0bbd55dcd4f45b706c29685c2f69d6673e3fbf87",
          "url": "https://github.com/relaystr/ndk/commit/c99cbaf6afa69179db6387b535e2c1a6c010c669"
        },
        "date": 1790856651879,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45642.2,
            "range": "45545-51343",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1634278,
            "range": "1630448-1642066",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "e1dc5b2d257001b641ca0711a666c90be2834fbf",
          "message": "Merge pull request #869 from relaystr/fix/blossom-nip94-tags\n\nfix: parse the BUD-08 nip94 field as a tag array",
          "timestamp": "2026-10-01T14:30:58+02:00",
          "tree_id": "c28db574a5023a04415b4231d188a81a9ca9a3b2",
          "url": "https://github.com/relaystr/ndk/commit/e1dc5b2d257001b641ca0711a666c90be2834fbf"
        },
        "date": 1790857980519,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 40365.2,
            "range": "39533-42910",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1876774,
            "range": "1840450-1918936",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "3921397d8c7d2e229d04576c9c3b55090c82385a",
          "message": "Merge pull request #873 from relaystr/chore/ndk-0.10.1\n\n0.10.1-dev.0 & dart formating",
          "timestamp": "2026-10-01T17:01:26+02:00",
          "tree_id": "5ece07d7b4f980153b90de0964be204521dd4dbe",
          "url": "https://github.com/relaystr/ndk/commit/3921397d8c7d2e229d04576c9c3b55090c82385a"
        },
        "date": 1790867018539,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 39389.2,
            "range": "38509-42697",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1675242,
            "range": "1634886-1731186",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "31aab632bec00dc7b976de4abe6a2c4c15c72bae",
          "message": "Merge pull request #876 from relaystr/release-36881009788\n\nchore(prerelease): publish ndk_drift 0.2.0-dev.1, ndk 0.10.1-dev.1, ndk_flutter 0.10.1-dev.1, ndk_objectbox 0.3.0-dev.1",
          "timestamp": "2026-10-01T17:11:01+02:00",
          "tree_id": "519c3cfce1fec42fbfcc99053f15572928de5a20",
          "url": "https://github.com/relaystr/ndk/commit/31aab632bec00dc7b976de4abe6a2c4c15c72bae"
        },
        "date": 1790867596862,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 39276.4,
            "range": "39013-44531",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1737368,
            "range": "1712942-1799554",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "daa7719fab81a2e179940f069727b8a608537718",
          "message": "Merge pull request #868 from relaystr/fix/macos-sample-app\n\nfix: run the sample app on macOS",
          "timestamp": "2026-10-01T19:20:41+02:00",
          "tree_id": "10427fb006e1a6490e56dee275ca036e263c4758",
          "url": "https://github.com/relaystr/ndk/commit/daa7719fab81a2e179940f069727b8a608537718"
        },
        "date": 1790875358097,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45242.8,
            "range": "45107-48419",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1732208,
            "range": "1725268-1784770",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "42ec216b870bb5f7b3a4dd2238b08c67c0a4c12d",
          "message": "Merge pull request #879 from relaystr/release-36987021243\n\nchore(release): publish ndk_drift 0.2.0, ndk 0.10.1, ndk_flutter 0.10.1, ndk_objectbox 0.3.0",
          "timestamp": "2026-10-02T11:02:43+02:00",
          "tree_id": "6047b40a328e25949c356ef18224069fd8535cd4",
          "url": "https://github.com/relaystr/ndk/commit/42ec216b870bb5f7b3a4dd2238b08c67c0a4c12d"
        },
        "date": 1790931869850,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46121,
            "range": "45795-49146",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1723162,
            "range": "1715968-1785890",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "b4cd24211eec166f51db1979802e2d7008373118",
          "message": "fix sample app release signing",
          "timestamp": "2026-10-02T11:41:52+02:00",
          "tree_id": "d83f20b0d7ce909b27aa1f286853d8508d6e9428",
          "url": "https://github.com/relaystr/ndk/commit/b4cd24211eec166f51db1979802e2d7008373118"
        },
        "date": 1790934242162,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 39627,
            "range": "39222-43002",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1753448,
            "range": "1696454-1787304",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "f8c68bca18564832b0d8e75db20a5cc1209a06d0",
          "message": "0.10.2",
          "timestamp": "2026-10-02T11:53:49+02:00",
          "tree_id": "9eab57f02a1c36af9f6762932a217b67c75a288b",
          "url": "https://github.com/relaystr/ndk/commit/f8c68bca18564832b0d8e75db20a5cc1209a06d0"
        },
        "date": 1790934942709,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46134.6,
            "range": "45967-52488",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1603470,
            "range": "1593626-1744818",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "4497e418e1c4d3a235a977215046053106ed1987",
          "message": "Merge pull request #877 from relaystr/fix/benchmark-pr-permissions\n\nfix(ci): allow benchmark workflow to comment on PRs",
          "timestamp": "2026-10-02T12:18:04+02:00",
          "tree_id": "e5af173db11466413d4c161cf6667c899fd37fb5",
          "url": "https://github.com/relaystr/ndk/commit/4497e418e1c4d3a235a977215046053106ed1987"
        },
        "date": 1790936401281,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 42042.6,
            "range": "41174-44038",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1502758,
            "range": "1476480-1533450",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "4d47c3de59c112922c2171cbdcd5d662ada7045e",
          "message": "Merge pull request #883 from relaystr/fix/visibility-padded-d-tag\n\nFix/visibility padded d tag",
          "timestamp": "2026-10-05T01:52:40+02:00",
          "tree_id": "2034c1d76f68275084849ab659e01b1f0899a253",
          "url": "https://github.com/relaystr/ndk/commit/4d47c3de59c112922c2171cbdcd5d662ada7045e"
        },
        "date": 1791158067274,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46276,
            "range": "46156-49416",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1600862,
            "range": "1595974-1601672",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "7f6257413686726c52b426af47b514af7c3c92e4",
          "message": "Merge pull request #881 from relaystr/chore/package-upgrades\n\nchore: package upgrades",
          "timestamp": "2026-10-06T10:28:01+02:00",
          "tree_id": "be1e43abb4db336a0eff5430102aa22ccc949943",
          "url": "https://github.com/relaystr/ndk/commit/7f6257413686726c52b426af47b514af7c3c92e4"
        },
        "date": 1791275409876,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 51777.2,
            "range": "51530-54457",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1805866,
            "range": "1799744-1812222",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "43d8113226090ca8ff33a1bdba39be9dd534e993",
          "message": "Merge pull request #862 from relaystr/feat/auth-handler\n\nfeat!: add AuthHandler to consent before an identity authenticates",
          "timestamp": "2026-10-06T18:00:24+02:00",
          "tree_id": "8e10830ca60781504db16f910a8eecb685f8af38",
          "url": "https://github.com/relaystr/ndk/commit/43d8113226090ca8ff33a1bdba39be9dd534e993"
        },
        "date": 1791302530122,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 29745.4,
            "range": "29223-33093",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 836824,
            "range": "823060-873352",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "7c51c23b8de69be7c5ec3d8afd0bc101c95c5102",
          "message": "Merge pull request #889 from relaystr/perf/web-noble-key-derivation\n\nperf(web): derive public keys with @noble/curves in NdkEventSignerFactory",
          "timestamp": "2026-10-07T11:48:25+02:00",
          "tree_id": "7704bc5c7d44c4e4da4e52583b81e38133bcb8bb",
          "url": "https://github.com/relaystr/ndk/commit/7c51c23b8de69be7c5ec3d8afd0bc101c95c5102"
        },
        "date": 1791366609600,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 51538.2,
            "range": "51291-57510",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1812454,
            "range": "1803606-1897366",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "037a777ab9c2237cb3583a958c8ddc86cfe3c2b0",
          "message": "Merge pull request #851 from relaystr/feat/nip46-switch-relays\n\nfeat: add NIP-46 switch_relays to Nip46EventSigner",
          "timestamp": "2026-10-07T12:16:26+02:00",
          "tree_id": "73b796612e10216d2c9a0ca9ffc53939b1323b3a",
          "url": "https://github.com/relaystr/ndk/commit/037a777ab9c2237cb3583a958c8ddc86cfe3c2b0"
        },
        "date": 1791368289577,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 51362,
            "range": "51118-54098",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1790722,
            "range": "1786280-1791654",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "eb6de33664cd54fe3be116487cdc08e80e136408",
          "message": "Merge pull request #886 from relaystr/fix/keep-app-user-agent\n\nfix: leave the app's websocket user agent untouched by default",
          "timestamp": "2026-10-07T12:23:58+02:00",
          "tree_id": "bfacb07fa3eb1c599c14f3dffb98e0e029dc6a39",
          "url": "https://github.com/relaystr/ndk/commit/eb6de33664cd54fe3be116487cdc08e80e136408"
        },
        "date": 1791368751154,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46490.6,
            "range": "46317-48887",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1704210,
            "range": "1680200-1714446",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "6582b60965f5bff611a444c8f9a18e8fac57fbb5",
          "message": "Merge pull request #895 from relaystr/release-37607138431\n\nchore(prerelease): publish ndk_drift 0.2.0-dev.0+1, ndk 0.11.0-dev.0, ndk_flutter 0.10.3-dev.0, ndk_objectbox 0.3.0-dev.0+1",
          "timestamp": "2026-10-09T13:50:09+02:00",
          "tree_id": "8ed7dc3f14ef71b6dc4b66e23373760fae73f69b",
          "url": "https://github.com/relaystr/ndk/commit/6582b60965f5bff611a444c8f9a18e8fac57fbb5"
        },
        "date": 1791546705432,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28029.8,
            "range": "27745-29969",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 800886,
            "range": "776578-863224",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "ca802d6b981c93381fa7a4f5ca32c578207e85fb",
          "message": "Merge pull request #899 from relaystr/fix/lettered-nip-identifiers\n\nfix(connectivity)!: support lettered NIP identifiers in RelayInfo",
          "timestamp": "2026-10-09T15:01:10+02:00",
          "tree_id": "4d9ca223fce43e2e94f3e546a24fe77de7a58f2f",
          "url": "https://github.com/relaystr/ndk/commit/ca802d6b981c93381fa7a4f5ca32c578207e85fb"
        },
        "date": 1791550984177,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45433.8,
            "range": "45301-51198",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1640906,
            "range": "1630124-1655506",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "63fa0f415370ff8ae5396206e46096f9fdcf8e5b",
          "message": "Merge pull request #900 from relaystr/release-37933912332\n\nchore(prerelease): publish ndk_drift 0.2.0-dev.1, ndk 0.11.0-dev.1, ndk_flutter 0.10.3-dev.1, ndk_objectbox 0.3.0-dev.1",
          "timestamp": "2026-10-12T22:36:31+02:00",
          "tree_id": "bf38a6c00ab02bb22ad9f506602cb9b04a0923cd",
          "url": "https://github.com/relaystr/ndk/commit/63fa0f415370ff8ae5396206e46096f9fdcf8e5b"
        },
        "date": 1791837498413,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46124.8,
            "range": "46030-49028",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1707470,
            "range": "1692750-1763862",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "6164ca1e75f3f6af6b7d00a757d026d8a111bbc9",
          "message": "Merge pull request #903 from relaystr/fix/drift-objectbox-prerelease-versions\n\nchore(release): bump ndk_drift and ndk_objectbox above their stable v…",
          "timestamp": "2026-10-12T22:55:45+02:00",
          "tree_id": "8ed2c04d67a1d7342691487a9954159d6a97d5ee",
          "url": "https://github.com/relaystr/ndk/commit/6164ca1e75f3f6af6b7d00a757d026d8a111bbc9"
        },
        "date": 1791838649028,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28443.2,
            "range": "28042-29733",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 846654,
            "range": "829748-860610",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "01565234eef1788ba8efcb852d6bf47e8a9c9320",
          "message": "Merge pull request #882 from relaystr/feat/ndk-sqlite3\n\nfeat(sqlite3): add ndk_sqlite3, a pure Dart SQLite cache manager",
          "timestamp": "2026-10-27T13:01:03+01:00",
          "tree_id": "fc04cc0c268d0402dcf33d13ce66faf853e32ed5",
          "url": "https://github.com/relaystr/ndk/commit/01565234eef1788ba8efcb852d6bf47e8a9c9320"
        },
        "date": 1793102592513,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 27271,
            "range": "26818-29648",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 836928,
            "range": "800846-1151122",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "bd95d5f82f48fab0577e676db836541b82b60e7d",
          "message": "Merge pull request #905 from relaystr/fix/hide-signer-app-login-on-web\n\nfix(ndk_flutter): hide signer app login button on web",
          "timestamp": "2026-10-27T13:27:22+01:00",
          "tree_id": "4316221acb1d2f19fad453014e99f6f3f0251465",
          "url": "https://github.com/relaystr/ndk/commit/bd95d5f82f48fab0577e676db836541b82b60e7d"
        },
        "date": 1793104165269,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46446.8,
            "range": "46305-48932",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1720692,
            "range": "1702268-1790964",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "ae9635eedc647464ff86fea42f7635a84fddda34",
          "message": "Merge pull request #904 from relaystr/fix/concurrent-same-event-broadcast\n\nfix: concurrent same event broadcast",
          "timestamp": "2026-10-27T13:32:05+01:00",
          "tree_id": "c218d64ec4d5abc586f83e50b488a7ba15e7000a",
          "url": "https://github.com/relaystr/ndk/commit/ae9635eedc647464ff86fea42f7635a84fddda34"
        },
        "date": 1793104516738,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 27957.4,
            "range": "27460-29307",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 820442,
            "range": "808840-839142",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "1dd5a3b9ed20faa9ee1601f5968a97637c69b042",
          "message": "Merge pull request #912 from relaystr/fix/apply-log-level-first\n\nfix: apply NdkConfig.logLevel before the use cases are built",
          "timestamp": "2026-10-27T13:41:35+01:00",
          "tree_id": "0ed12f26beed6d8a0ebee314c2dad2d532ee01ec",
          "url": "https://github.com/relaystr/ndk/commit/1dd5a3b9ed20faa9ee1601f5968a97637c69b042"
        },
        "date": 1793104995092,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45763.6,
            "range": "45611-49933",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1732622,
            "range": "1715070-1753014",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "e8dd0c28e879bde335f225d1fd8c287f8ef7bb8d",
          "message": "Merge pull request #914 from relaystr/fix/nip65-merge-repeated-relays\n\nfix(nip65): merge the markers of a relay listed more than once",
          "timestamp": "2026-10-27T13:53:29+01:00",
          "tree_id": "f7eb7fd3aa49371f4811a648fbb6be254203cf34",
          "url": "https://github.com/relaystr/ndk/commit/e8dd0c28e879bde335f225d1fd8c287f8ef7bb8d"
        },
        "date": 1793105731590,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 40426.4,
            "range": "40248-43727",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1930666,
            "range": "1879630-1955232",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "4d93cdbb4d1d8c52b43e53b5c63e552b4c638c32",
          "message": "Merge pull request #915 from relaystr/fix/transport-disconnect-error\n\nfix(transport): report why a connection failed instead of a timeout",
          "timestamp": "2026-10-27T14:50:18+01:00",
          "tree_id": "5c332d1cfddb0576ed8ba42272d420529d44a495",
          "url": "https://github.com/relaystr/ndk/commit/4d93cdbb4d1d8c52b43e53b5c63e552b4c638c32"
        },
        "date": 1793109123169,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 51924,
            "range": "51663-56936",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1796768,
            "range": "1790614-1818896",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "a58d925684d09745992a093edcb833ba6af93b53",
          "message": "Merge pull request #888 from relaystr/fix/nip77-idle-timeout\n\nfix(nip77)!: replace the overall deadline with open and idle timeouts",
          "timestamp": "2026-10-27T15:55:43+01:00",
          "tree_id": "01f236b480265fa4e128845174f71a1ec3b55282",
          "url": "https://github.com/relaystr/ndk/commit/a58d925684d09745992a093edcb833ba6af93b53"
        },
        "date": 1793113050899,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46408,
            "range": "46194-49491",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1712518,
            "range": "1706166-1734732",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "dea92aa0e7cd24663144e8c81f4552dab82b88ae",
          "message": "Merge pull request #887 from relaystr/refactor/relay-info-on-demand\n\nRefactor/relay info on demand",
          "timestamp": "2026-10-28T10:38:25+01:00",
          "tree_id": "1959d23cf280238a87a37eaf744fbba097cdfc88",
          "url": "https://github.com/relaystr/ndk/commit/dea92aa0e7cd24663144e8c81f4552dab82b88ae"
        },
        "date": 1793180407304,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46595,
            "range": "46360-52473",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1641586,
            "range": "1630382-1665978",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "3c7c0f288569ded141e5c7ab04c628507b56ac95",
          "message": "Merge pull request #896 from relaystr/feat/nip49\n\nfeat: add NIP-49 private key encryption and sample app page",
          "timestamp": "2026-10-28T11:20:31+01:00",
          "tree_id": "bdac3b5b566fecc2a8b495c9e876f808830b0c5a",
          "url": "https://github.com/relaystr/ndk/commit/3c7c0f288569ded141e5c7ab04c628507b56ac95"
        },
        "date": 1793182968413,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28824.4,
            "range": "28179-30253",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 803648,
            "range": "787952-832912",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "b4c5f64b05430b29fa044a432f5f78f8af85f25c",
          "message": "Merge pull request #908 from relaystr/fix/broadcast-signer-before-inflight\n\nfix(broadcast): verify signer before marking event in flight",
          "timestamp": "2026-10-28T11:47:22+01:00",
          "tree_id": "2df40212169d98b3a20deba15760a42eabe11959",
          "url": "https://github.com/relaystr/ndk/commit/b4c5f64b05430b29fa044a432f5f78f8af85f25c"
        },
        "date": 1793184620343,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 39225.8,
            "range": "39080-41587",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1400224,
            "range": "1397496-1407164",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "828d42ead6c67920c6b017ca7a90938fbd13441c",
          "message": "Merge pull request #913 from relaystr/fix/ndk-flutter-file-picker-deprecation\n\nfix(ndk_flutter): drop saveFile params deprecated by file_picker",
          "timestamp": "2026-10-28T11:54:20+01:00",
          "tree_id": "f3ba87780450dd24c8d8aa857e92f0ca56792433",
          "url": "https://github.com/relaystr/ndk/commit/828d42ead6c67920c6b017ca7a90938fbd13441c"
        },
        "date": 1793185065880,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46757.6,
            "range": "46645-49844",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1639946,
            "range": "1632276-1654172",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "de6f0db4552c938389b1f9a693f075fb5ef5a26d",
          "message": "Merge pull request #929 from relaystr/release-40675788301\n\nchore(prerelease): publish ndk_drift 0.2.1-dev.1, ndk 0.11.0-dev.2, ndk_flutter 0.10.3-dev.2, ndk_objectbox 0.3.1-dev.1, ndk_sqlite3 0.1.1-dev.0",
          "timestamp": "2026-10-28T13:52:24+01:00",
          "tree_id": "a9a14d736a346a220245a85163ed6e06454d2dc1",
          "url": "https://github.com/relaystr/ndk/commit/de6f0db4552c938389b1f9a693f075fb5ef5a26d"
        },
        "date": 1793192043496,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 27127.2,
            "range": "26701-34767",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 793146,
            "range": "753168-816788",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "572f35ef30f1c86d04070fd340468a563e90b762",
          "message": "Merge pull request #898 from relaystr/refactor/extract-sembast\n\nrefactor!: move Sembast out of ndk into ndk_sembast",
          "timestamp": "2026-10-29T12:27:22+01:00",
          "tree_id": "654f1f62fa75b891b65070574845368fc584901f",
          "url": "https://github.com/relaystr/ndk/commit/572f35ef30f1c86d04070fd340468a563e90b762"
        },
        "date": 1793273368599,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45573,
            "range": "45446-49685",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1687888,
            "range": "1682320-1698572",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "8bf70bbc9cf1aa6cc195d9b707f449fca9bacfed",
          "message": "Merge pull request #939 from frnandu/fix/nwc-09-12-extensions\n\nfix(nwc): recognize lookup payment and BOLT12 extensions",
          "timestamp": "2026-10-29T21:07:20+01:00",
          "tree_id": "c0e0114efc7721226eb9fd08a7ee77b229b0e827",
          "url": "https://github.com/relaystr/ndk/commit/8bf70bbc9cf1aa6cc195d9b707f449fca9bacfed"
        },
        "date": 1793304552691,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46060.2,
            "range": "45810-49074",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1614104,
            "range": "1601090-1630260",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "a693f613ef57e011c6bc6e192784d80839ec1fdd",
          "message": "Merge pull request #938 from relaystr/fix/sqlite3-ndk-extensions\n\nfix(sqlite3): use a local copy of the storage extensions moved out of ndk",
          "timestamp": "2026-10-30T15:55:44+01:00",
          "tree_id": "290fc03eb5b575b5350a233e6cfda21c25e01246",
          "url": "https://github.com/relaystr/ndk/commit/a693f613ef57e011c6bc6e192784d80839ec1fdd"
        },
        "date": 1793372250398,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 47066.6,
            "range": "46566-52085",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1676706,
            "range": "1659138-1717346",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "5d800f7092d6698f3358eeea4734a562dc602082",
          "message": "Merge pull request #937 from relaystr/feat/nip05-cache-by-identifier\n\nfeat(nip05)!: key the NIP-05 cache by identifier and persist not found",
          "timestamp": "2026-10-30T16:02:32+01:00",
          "tree_id": "95a0300385a2bd3d52d0f906b7e5ac8606284f84",
          "url": "https://github.com/relaystr/ndk/commit/5d800f7092d6698f3358eeea4734a562dc602082"
        },
        "date": 1793372676261,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46589,
            "range": "46463-51042",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1606816,
            "range": "1602518-1617728",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "9aecf19bad4a5b15f8b6028363fcc561c02ffb2a",
          "message": "Merge pull request #933 from relaystr/feat/nip77-load-event-ids-with-created-at\n\nfeat: add CacheManager.loadEventIdsWithCreatedAt for the NIP-77 local set (fixes #885)",
          "timestamp": "2026-10-30T16:03:58+01:00",
          "tree_id": "4b4a63c8d3bc6f867242bebac438efa2d1590b32",
          "url": "https://github.com/relaystr/ndk/commit/9aecf19bad4a5b15f8b6028363fcc561c02ffb2a"
        },
        "date": 1793372789705,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 31119,
            "range": "30355-33567",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 943194,
            "range": "871094-985038",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "14b630908e2cd696f88efaa6288b44f7f0bbe467",
          "message": "Merge pull request #941 from relaystr/fix/sqlite3-nip05-identifier\n\nfix(sqlite3): use Nip05.identifier in the local storage extensions",
          "timestamp": "2026-10-30T16:31:19+01:00",
          "tree_id": "3207c92e1bee4b50a43afd63ca069bd345c93e97",
          "url": "https://github.com/relaystr/ndk/commit/14b630908e2cd696f88efaa6288b44f7f0bbe467"
        },
        "date": 1793374399386,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 50740.4,
            "range": "50565-53928",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1823130,
            "range": "1817708-1839500",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "0e2bd86ac36896b30f0a715599caad34490862cf",
          "message": "Merge pull request #945 from relaystr/fix/nwc-notification-optional-preimage\n\nfix(nwc): optional preimage/fees_paid in notifications, 10s default request timeout",
          "timestamp": "2026-11-02T10:43:35+01:00",
          "tree_id": "298c11e0bcbfd1d4399d1a0a095601a5b5684a82",
          "url": "https://github.com/relaystr/ndk/commit/0e2bd86ac36896b30f0a715599caad34490862cf"
        },
        "date": 1793612769362,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 39838.4,
            "range": "39677-44582",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1393444,
            "range": "1388594-1406586",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "68782063+nogringo@users.noreply.github.com",
            "name": "Nogringo",
            "username": "nogringo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "0fef14f19bc68b01584ed570c78bc268be3295dd",
          "message": "Merge pull request #931 from relaystr/feat/nip11-full-relay-info\n\nfeat(connectivity)!: read the full NIP-11 document in RelayInfo",
          "timestamp": "2026-11-04T09:36:43+01:00",
          "tree_id": "1140c1c87b35fc8570d1fd43b2c5edc3d3fe656b",
          "url": "https://github.com/relaystr/ndk/commit/0fef14f19bc68b01584ed570c78bc268be3295dd"
        },
        "date": 1793781562032,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 46053.6,
            "range": "45886-48604",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1605584,
            "range": "1589670-1659744",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "c9d9b941527b0905c7db1893a0197aef75c52fe9",
          "message": "Merge pull request #947 from relaystr/ci/update-checkout\n\nci: update actions checkout  to v7",
          "timestamp": "2026-11-04T09:49:08+01:00",
          "tree_id": "419c8b2d50c9b3f07bd80d0219aff5788e722ada",
          "url": "https://github.com/relaystr/ndk/commit/c9d9b941527b0905c7db1893a0197aef75c52fe9"
        },
        "date": 1793782258889,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 51607.2,
            "range": "51425-55932",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1800846,
            "range": "1798118-1813766",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "d3906bc14dc40c9629cfe539d073c51409a258b0",
          "message": "Merge pull request #951 from relaystr/docs/speed-to-production\n\ndocs: speed to production",
          "timestamp": "2026-11-04T16:20:01+01:00",
          "tree_id": "bd1153af83bd13ab200008748264fcde43741e2b",
          "url": "https://github.com/relaystr/ndk/commit/d3906bc14dc40c9629cfe539d073c51409a258b0"
        },
        "date": 1793805719169,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 45679.6,
            "range": "45507-48681",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1707314,
            "range": "1695284-1719006",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "e3423fa9252faaaa6134baf9fb88e16dd88dfc33",
          "message": "Merge pull request #948 from relaystr/deps/replace-pretty-qr\n\nchore: replace pretty_qr_code with qr, dependency issues",
          "timestamp": "2026-11-18T10:44:23+01:00",
          "tree_id": "396ceb2dd266fa7d9b7ae1fe6e67e97b4eb94053",
          "url": "https://github.com/relaystr/ndk/commit/e3423fa9252faaaa6134baf9fb88e16dd88dfc33"
        },
        "date": 1794995199888,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 48605,
            "range": "48402-51181",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1531010,
            "range": "1520404-1549500",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "bacd53bb4a493013f15b68cce11e3e7c7ac98628",
          "message": "Merge pull request #957 from relaystr/feat/Ephemeral-Gift-Wrap-Event\n\nfeat: EphemeralGiftWrapEventKind",
          "timestamp": "2026-11-20T11:07:16+01:00",
          "tree_id": "d43170048d6620f7166a45f6da8c67b6a5cfc4ea",
          "url": "https://github.com/relaystr/ndk/commit/bacd53bb4a493013f15b68cce11e3e7c7ac98628"
        },
        "date": 1795169380854,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 33407.2,
            "range": "31249-38147",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1019034,
            "range": "935850-1169202",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "efcb5a4713920bff4f9d4d8c564476ec1759b3f2",
          "message": "Merge pull request #959 from relaystr/feat/Ephemeral-Gift-Wrap-Event\n\nfix: allow createdAt override",
          "timestamp": "2026-11-20T11:43:26+01:00",
          "tree_id": "55933049b546e1ce12e04cb0b4836696fbf86924",
          "url": "https://github.com/relaystr/ndk/commit/efcb5a4713920bff4f9d4d8c564476ec1759b3f2"
        },
        "date": 1795171521899,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 42626,
            "range": "42393-46148",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1342394,
            "range": "1326678-1345422",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "091bd38574d90148afc1170d05cfb8fbaab16f37",
          "message": "Merge pull request #961 from relaystr/feat/Ephemeral-Gift-Wrap-Event\n\nfix: propagete explicit createdAt for the gift wrap event",
          "timestamp": "2026-11-20T11:54:59+01:00",
          "tree_id": "4a23ca452739b03a203ddd358240279bfd173ff5",
          "url": "https://github.com/relaystr/ndk/commit/091bd38574d90148afc1170d05cfb8fbaab16f37"
        },
        "date": 1795172221808,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 48637.4,
            "range": "48390-51290",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1556464,
            "range": "1553048-1567714",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "a3d9893a388e637e8ec1c3bb04ec83780bf59b16",
          "message": "Merge pull request #968 from relaystr/chore/formatting\n\nchore(fix): formatting issues",
          "timestamp": "2026-12-03T18:17:02+01:00",
          "tree_id": "2c646749ff52a50a7bb2b33caf7466afc49bc09b",
          "url": "https://github.com/relaystr/ndk/commit/a3d9893a388e637e8ec1c3bb04ec83780bf59b16"
        },
        "date": 1796318358913,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 48242.2,
            "range": "48014-54457",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1538776,
            "range": "1530538-1552128",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "distinct": true,
          "id": "d850bb929ac069925cc991f2afa2a0903422e406",
          "message": "chore(fix): generated localizations",
          "timestamp": "2026-12-03T18:30:57+01:00",
          "tree_id": "5483c6421945d42554988b39270599a7c2967e86",
          "url": "https://github.com/relaystr/ndk/commit/d850bb929ac069925cc991f2afa2a0903422e406"
        },
        "date": 1796319173154,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 49033.2,
            "range": "48804-52018",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1516714,
            "range": "1508232-1563766",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "2e3ad0c033c6e4235e7ec964238ffd37196a609f",
          "message": "Merge pull request #969 from relaystr/release-47163322249\n\nchore(prerelease): publish ndk_drift 0.2.1-dev.2, ndk 0.11.0-dev.3, ndk_flutter 0.10.3-dev.3, ndk_objectbox 0.3.1-dev.2, ndk_sembast 0.2.0-dev.0, ndk_sqlite3 0.1.1-dev.1",
          "timestamp": "2026-12-03T18:35:42+01:00",
          "tree_id": "e4c48e6105281d141fae6813cc15a9a5a6b49b9c",
          "url": "https://github.com/relaystr/ndk/commit/2e3ad0c033c6e4235e7ec964238ffd37196a609f"
        },
        "date": 1796319474714,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 49768.4,
            "range": "49405-52533",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1584208,
            "range": "1551454-1598508",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "fa08144d893432dea8f3526de4d5e25a3580f5df",
          "message": "Merge pull request #956 from relaystr/refactor/extract-ndk-core\n\nRefactor/extract ndk core",
          "timestamp": "2026-12-04T11:57:39+01:00",
          "tree_id": "bd676fde8c766c7fa0796c3b22cc86049814ab06",
          "url": "https://github.com/relaystr/ndk/commit/fa08144d893432dea8f3526de4d5e25a3580f5df"
        },
        "date": 1796381972133,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 43552.8,
            "range": "43363-45830",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1631780,
            "range": "1620876-1640684",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "0be5300b444bf546749c798f3728b47135a2c126",
          "message": "Merge pull request #970 from relaystr/fix/master-ci-after-966-967\n\nfix: restore master build after #966 and #967",
          "timestamp": "2026-12-05T22:35:14+01:00",
          "tree_id": "6e19cf4f66a5b92f677ec31280fe16d1a5d98b59",
          "url": "https://github.com/relaystr/ndk/commit/0be5300b444bf546749c798f3728b47135a2c126"
        },
        "date": 1796506610850,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 42664.8,
            "range": "42541-45118",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1323970,
            "range": "1317366-1333590",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "committer": {
            "email": "frnandu@atomicmail.io",
            "name": "fmar",
            "username": "frnandu"
          },
          "distinct": true,
          "id": "36dd840f9948e2134a7ba74c6b25243e6b36463f",
          "message": "wallet allod support",
          "timestamp": "2026-12-05T22:41:10+01:00",
          "tree_id": "814161d7336c423c5f92fc96ad4fc57421786f71",
          "url": "https://github.com/relaystr/ndk/commit/36dd840f9948e2134a7ba74c6b25243e6b36463f"
        },
        "date": 1796506992957,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 48004.8,
            "range": "47844-50791",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1514530,
            "range": "1509114-1526968",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "2ff3c844b09036e77d091428d34577653aa32f30",
          "message": "Merge pull request #965 from relaystr/frnandu/update-objectbox-to-work-with-flutter-3.50\n\nchore(objectbox): require objectbox 6.0.0-rc.1",
          "timestamp": "2026-12-05T22:50:01+01:00",
          "tree_id": "c3e50a21282db9624c26629f973361511db79009",
          "url": "https://github.com/relaystr/ndk/commit/2ff3c844b09036e77d091428d34577653aa32f30"
        },
        "date": 1796507519162,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 43420,
            "range": "43207-45942",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1674586,
            "range": "1663262-1689822",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "b0afecc2ceef8edf6ef88287ce5e8189915bb321",
          "message": "Merge pull request #972 from relaystr/feat/remove-fetched-ranges\n\nfeat: remove fetched ranges",
          "timestamp": "2026-12-09T10:13:51+01:00",
          "tree_id": "a7ed625b7d879de3f268b9cb95d72c890bf96c14",
          "url": "https://github.com/relaystr/ndk/commit/b0afecc2ceef8edf6ef88287ce5e8189915bb321"
        },
        "date": 1796807811505,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 48091,
            "range": "47837-50811",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1523432,
            "range": "1508308-1538094",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "684bf23e94107f81d1838dcaa6d8ce9b1691b4a9",
          "message": "Merge pull request #975 from relaystr/fix/objectbox-incompatible-schema\n\nfix(objectbox): recover from stores with an incompatible schema instead of hanging",
          "timestamp": "2026-12-09T18:29:44+01:00",
          "tree_id": "65a6b5f302b978629b87aa5dc109c33ca5627540",
          "url": "https://github.com/relaystr/ndk/commit/684bf23e94107f81d1838dcaa6d8ce9b1691b4a9"
        },
        "date": 1796837478961,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28469,
            "range": "28141-31422",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 865860,
            "range": "856372-882778",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "f261885459c7d2df3eff9a3292274f4027f82e8a",
          "message": "Merge pull request #974 from relaystr/refactor/extract-blossom\n\nrefactor: extract blossom",
          "timestamp": "2026-12-10T14:14:58+01:00",
          "tree_id": "29b513efa2eef19a1668a4e9917ab986e5114157",
          "url": "https://github.com/relaystr/ndk/commit/f261885459c7d2df3eff9a3292274f4027f82e8a"
        },
        "date": 1796908595187,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 28823,
            "range": "28575-31213",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 853004,
            "range": "842400-894162",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "2de01e446e53d26da3cf05742ceef78525bb0c58",
          "message": "Merge pull request #976 from relaystr/refactor/ectract-cashu\n\nrefactor: extract cashu into seperate package",
          "timestamp": "2026-12-10T17:10:46+01:00",
          "tree_id": "5938bb3972e1f98bae3d287c680a7aa0dbcec298",
          "url": "https://github.com/relaystr/ndk/commit/2de01e446e53d26da3cf05742ceef78525bb0c58"
        },
        "date": 1796919186208,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 42506.2,
            "range": "42298-44589",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1329084,
            "range": "1321588-1342586",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "8121b9af109de74c15cdaedd3fc34c874e93c806",
          "message": "Merge pull request #977 from relaystr/ci/shard-tests\n\nchore(ci): shard tests",
          "timestamp": "2026-12-12T16:18:38+01:00",
          "tree_id": "75c1dd2630d00a93d0a6aa15b783fce8dd9ab457",
          "url": "https://github.com/relaystr/ndk/commit/8121b9af109de74c15cdaedd3fc34c874e93c806"
        },
        "date": 1797088831760,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 49397.4,
            "range": "49193-52148",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1546582,
            "range": "1541486-1592936",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "frnandu@atomicmail.io",
            "name": "frnandu",
            "username": "frnandu"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "cc7e3b3ce4fc49eb762272366b96bfd41334a2ca",
          "message": "Merge pull request #978 from relaystr/frnandu/wallet-allod-improvements\n\nfix(ndk_flutter): open installed Allod app and tidy wallet chooser",
          "timestamp": "2026-12-13T01:35:08+01:00",
          "tree_id": "c783375bb0dba300b0a59d214d8e4c77bb333fef",
          "url": "https://github.com/relaystr/ndk/commit/cc7e3b3ce4fc49eb762272366b96bfd41334a2ca"
        },
        "date": 1797122214978,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 43185,
            "range": "43107-45388",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 1321342,
            "range": "1315076-1325930",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "58687994+1-leo@users.noreply.github.com",
            "name": "Leo",
            "username": "1-leo"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "9428771f95a3f4ee897d3b1d9c53fb413cd9eee5",
          "message": "Merge pull request #979 from relaystr/chore/agent-instructions\n\nchore: agent intstructions",
          "timestamp": "2026-12-14T16:03:49+01:00",
          "tree_id": "eaf4296e32b41211cf685e3267b6728e3279af11",
          "url": "https://github.com/relaystr/ndk/commit/9428771f95a3f4ee897d3b1d9c53fb413cd9eee5"
        },
        "date": 1797260726935,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "RustEventVerifier.verify",
            "value": 30227.2,
            "range": "29756-31651",
            "unit": "ns/op",
            "extra": "9 samples x 5000 operations after 1000 warmup operations"
          },
          {
            "name": "RustEventVerifier.verify.large_event",
            "value": 879350,
            "range": "840664-903068",
            "unit": "ns/op",
            "extra": "9 samples x 500 operations after 100 warmup operations; 200 tags with 1 KiB values, 64 KiB content"
          }
        ]
      }
    ]
  }
}
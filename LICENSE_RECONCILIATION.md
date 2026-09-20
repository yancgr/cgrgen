# CGD licensing source reconciliation

This review branch captures the existing CGD implementation; it is not a new
functional change, release, or instruction to pull into SAP.

## Provenance and scope

- Published baseline: `b7bb78a531829d6d317033e1c5e06f6a0ac7e561`,
  `License generation`, August 4, 2025.
- Supplied SAP export: `CGR_GEN_20260920_234458.zip`.
- Archive SHA-256:
  `CA340869C72ABD3555903BD2F701AD6765E8BAABC485BBEE88386C621117547E`.
- Root package: `/CGR/GEN`; distributable runtime subpackage: `/CGR/LICENSE`.
- All 29 included serialized object files are byte-for-byte copies of the
  export. The thirtieth included file, `.abapgit.xml`, additionally preserves
  the repository name and excludes the internal admin directory.
- `FOLDER_LOGIC=FULL` matches the export and retains the actual package split.
  Six existing files move from `src/` to `src/#cgr#license/`; they are not
  separate replacement SAP objects.
- The baseline `readme` is preserved. `.gitignore` and this document are new
  repository-only safeguards/documentation.
- Fresh CGD source reads of `/CGR/CL_LICENSE` and `/CGR/INSTALL_LICENSE`
  match the exported sources after line-ending normalization.

## Object inventory

| Package | Object type | Object |
|---|---|---|
| `/CGR/GEN` | DEVC | `/CGR/GEN` |
| `/CGR/GEN` | DTEL | `/CGR/VALID_TO` |
| `/CGR/GEN` | TABL (structure) | `/CGR/LICENSE_KEY_FIELDS` |
| `/CGR/GEN` | TOBJ | `/CGR/LICENSES` (maintenance object for `/CGR/LICENSE`) |
| `/CGR/LICENSE` | DEVC | `/CGR/LICENSE` |
| `/CGR/LICENSE` | CLAS | `/CGR/CL_LICENSE` |
| `/CGR/LICENSE` | DOMA | `/CGR/PROD_KEY` |
| `/CGR/LICENSE` | DTEL | `/CGR/PRODUCT_KEY` |
| `/CGR/LICENSE` | DTEL | `/CGR/PRODUCT_NAME` |
| `/CGR/LICENSE` | FUGR | `/CGR/LICENSE`, including generated includes/screen |
| `/CGR/LICENSE` | PROG | `/CGR/INSTALL_LICENSE` |
| `/CGR/LICENSE` | TABL | `/CGR/LICENSE` |
| `/CGR/LICENSE` | TRAN | `/CGR/LICENSE`, starts `/CGR/INSTALL_LICENSE` |

The exported `/CGR/` namespace descriptor is also retained. The obsolete
`/CGR/INST_LIC` transaction is not in the supplied export and is not recreated.
The descriptor carries CGR component release `104` (the old Git baseline
had `101`); this is preserved SAP metadata, not a new Git release/version tag.

The captured runtime verifies signed `CGR1:` licenses using a pinned public
certificate and accepts `SLIC_SYSID` in its validation interface. The installer
reads a local text file. Old unsigned/obfuscated license keys from the earlier
Git implementation are not a supported fallback in this captured validator;
customer upgrades need compatible signed licenses before activation.

## Internal signing content is deliberately excluded

The export also contains six files under `src/#cgr#license_admin/`: the admin
package, `/CGR/CL_LICENSE_SIGNER` (source/XML), `/CGR/GENERATE_LICENSE`
(source/XML), and transaction `/CGR/GEN_LIC`. They remain in the original
local ZIP, not in this distributable repository or its new commit.

Runtime objects have no dependency on those admin objects. Signing depends
on the runtime class and SAP SSF configuration for application `CGRLIC`.
The archive contains no signing private key or license-table data. Source
control does not replace a secure backup of the signing PSE/private key.

The runtime certificate is public verification material, not a private key.
No ABAP or DDIC logic was changed during reconciliation. In particular,
the legacy `/CGR/LICENSE_KEY_FIELDS-SYSTEM_ID` remains `SYST_SYSID`; the new
validator and the excluded generator use `SLIC_SYSID`. Review any remaining
uses of the legacy structure separately. Administrative access to the signer
and installer also deserves a separate authorization review.

## Required checks before any pull

1. This branch must be reviewed and explicitly published first. Do not pull
   the old `main` into CGD to reconcile SAP-only changes.
2. Confirm the installed abapGit handles the namespaced directory ignore:
   `/src/#cgr#license_admin/*`. Current upstream filters matching local and
   remote files, but installed-version behavior has not been verified here.
3. Inspect abapGit's comparison before importing. It must propose no deletion
   or change of `/CGR/LICENSE_ADMIN`, its signer/generator, or `/CGR/GEN_LIC`.
   Stop if any such action appears. Also stop for unexpected object deletion,
   package reassignment, inactive-version conflict, or source difference.
4. Verify the FULL folder mapping resolves to `/CGR/LICENSE`, not a newly
   invented package. Preserve CGD's existing package assignments.
5. Do not select package-wide activation or unrelated objects. This capture
   should not need a source overwrite on the CGD system from which it came.
6. Test installation/activation on a controlled target before a customer
   release. Reconciliation itself did not execute licensing business logic,
   install a license, or run ABAP Unit.

Ignoring admin files does **not** make their package available to a second
overlapping abapGit repository. The `/CGR/GEN` repository still owns its
subpackage tree. A separately registered private admin repository requires
an agreed ownership redesign. Do not turn on `Ignore Sub-Packages` now:
that would also exclude the runtime package. No SAP package/repository
settings were changed for this review branch.

Relevant upstream references:

- [Folder logic and ignore configuration](https://docs.abapgit.org/user-guide/repo-settings/dot-abapgit.html)
- [Ignore matching](https://github.com/abapGit/abapGit/blob/main/src/repo/zcl_abapgit_dot_abapgit.clas.abap)
- [Local serialization filtering](https://github.com/abapGit/abapGit/blob/main/src/objects/core/zcl_abapgit_serialize.clas.abap)
- [Remote file filtering](https://github.com/abapGit/abapGit/blob/main/src/repo/zcl_abapgit_repo.clas.abap)
- [Repository/package overlap validation](https://github.com/abapGit/abapGit/blob/main/src/repo/zcl_abapgit_repo_srv.clas.abap)

This repo describes in detail the computational work performed in the paper *Enantiodivergent Evolution of a De Novo Protein for Enzymatic 
[2+2] Photocycloaddition Activity*, Boesen et al., 2026. The directory *SCS_parameterisation* contains files for the parameterisation of the ncAA succinimido-*S*-thioxanthone for simulation of this amino acid integrated into the sequence of the *de novo* protein ABLE. The directory *Simulations* contains files to run said simulations. Both are performed using Amber25. This readme contains step-by-step explanations of the processes followed in each directory.


## SCS_parameterisation

This is a home-brewed process for parameterisation of noncanonical amino acids (ncAAs) for simulation in Amber. It can in theory be applied to any ncAA. The steps are:
1) Generate a .prepin file for the ncAA
2) Generate a .frcmod file for the ncAA 
The first step is relatively straightforward. The second step is a bit more involved. The reasoning behind the more complicated steps can be found later in this readme.
#### 0) Generate a .pdb file
Make a PDB file of your ncAA any way you can. For example, make a SMILES structure of your ncAA and then convert it to PDB in ChemDraw. This should be your lone ncAA, not bonded to anything else, with amino and caboxy groups fully intact.
Open this PDB structure with a text editor and manually change the residue name and atom name columns appropriately. The residue must have a name not present in Tleap's set of residue/ligand/ions. Atoms must all have unique names. These can be anything you like, but it is advisable to use names analogous to cAA atoms where possible (e.g. C, CA, CO, N, CB,CG). Hydrogen atoms must be included.
#### 1) Generate a .prepin file
 The ultimate aim of this step is to make a `.prepin` file that contains partial atom charges and gaff atom types. Here partial charges are derived using Gaussian, but this can just as well be done by simply by antechamber's `-c bcc` option (as seen in https://ambermd.org/tutorials/basic/tutorial5/) if Gaussian is not available.
First, generate the gaussian input file (`SCS.gau`) from `SCS.pdb` and run it, storing the output file as `SCS.gau.out`. The charges in this output are converted into an Amber-compatible format (`SCS.mol2`) by antechamber:
```
antechamber -fi pdb -i SCS.pdb -fo gcrt -o SCS.gau
g09 < SCS.gau > SCS.gau.out
antechamber -fi gout -i SCS.gau.out -fo ac -o SCS.ac -c resp -rn SCS
```
Next make a mainchain file (`SCS.mc`) file, which must be manually written (again, as seen in https://ambermd.org/tutorials/basic/tutorial5/) to define which atoms should be removed and bonded to integrate the SCS residue in a protein chain. Once written, it can be combined with `SCS.ac` to finally generate `SCS.prepin`.
```
prepgen -i SCS.ac -o SCS_wrong-atoms.prepin -m SCS.mc -rn SCS
```
Here I had to change some of the atom names. I prefer to have the atom names in the core part follow the canonical amino acid atom naming conventions, so here I rename some of the atoms in the `prepin` file to change `SCS_wrong-atoms.prepin` into `SCS.prepin`, now matching those in the PDB file containing the SCS-containing protein that we want to simulate.
#### 2) Generate a .frcmod file
 `.frcmod` files contain parameters for atom masses, bond lengths, and dihedral angle ideals and rotational energies. Our ncAA will require a `.frcmod` that contains parameters taken from multiple databases, and there is no automatic way of doing this. It is necessary because cAAs are parameterised by values stored in the Amber database (parm10.dat), which only describes atoms present in cAAs, and therefore cannot describe the variety of atom types that might be present in ncAAs. For such atoms, the Generalised Amber ForceField (GAFF) database is preferable. The GAFF database was made to describe more diverse organic molecule ligands such as drugs and cofactors, so contains parameters appropriate for ncAAs. GAFF's intended use for ligands however causes a problem, in that ligands are obviously not bonded to protein. As such, there are no parameters that describe bonds between Amber- and GAFF-typed atoms, which are necessarily present in our case at the interface between our ncAA and the surrounding cAAs. For this reason, Tleap will fail to parameterise ncAA-containing proteins generated with this method unless provided with a `.frcmod` file that describes such bonds.
 
The `.prepin` and protein structure files are first submitted to Tleap in order to purposefully trigger an error message that will tell us which parameters must be provided for the atoms backbone atoms that bridge between the GAFF-typed SCS and the Amber-typed amino acids surrounding it (`tleap_bberror.out`)
```
tleap -i tleap_bberror.in > tleap_bberror.out
```
The relevant lines in this output are, for example:
```
Could not find bond parameter for atom types: C - n
```
In these lines we can see the bridge between Amber atom types, in UPPERCASE letters, and GAFF atom types, in lowercase. We need to supply parameters for these bonds, and will do so in the file `SCS_bb.frcmod`.
 In the Amber ff14SB and GAFF databases there will only ever be upper or lowercase letters, but we need to submit parameters to satisfy each of these "hybrid" bonds. We will get these parameters from the Amber ff14SB database and label them with the hybrid bonds. In this way, the peptide bonds between cAAs and ncAAs will have Amber parameters, so that the entire backbone has parameters that are best suited to protein. Most of the parameters we need can be found by manually scanning the Amber ff14SB database for analogous parameters (`$AMBERHOME/dat/leap/parm/parm10.dat`), but some cannot. For those not in ff14SB we will refer to a `.frcmod` file with Amber parameters for all atoms of a triglyceride `GCG_-aY.frcmod`, made by:
```
antechamber -fi pdb -i GCG.pdb -fo mol2 -o GCG.mol2 -at gaff
parmchk2 -i GCG.mol2 -f mol2 -o GCG_-aY.frcmod -a Y -p $AMBERHOME/dat/leap/parm/parm10.dat
```
Our `SCS_bb.frcmod` file can now be populated with the hybrid-typed bond descriptors alongside Amber-derived parameters found in either the Amber ff14SB database (`$AMBERHOME/dat/leap/parm/parm10.dat`) or `GCG_-aY.frcmod`. Below is a table of all parameters needed for ncAA parameterisation, along with where the lines were found. The final column is the information that is actually put into the `SCS_bb.frcmod` file.

| Hybrid bond | Type  | Amber bond, Amber ff14SB parameter                                                                                                                                                   | Hybrid bond, Amber ff14SB parameter                                                                                                                              |
| ----------- | ----- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| C -n        | BOND  | C -N   490.0    1.335                                                                                                                                                                | C -n   490.0    1.335                                                                                                                                            |
| CX-C -n     | ANGLE | CX-C -N     70.0      116.60    AA general  (was CT-C-N)<br>*from parm10.dat*                                                                                                        | CX-C -n    70.0      116.60    AA general  (was CT-C-N)                                                                                                          |
| c -N -CX    | ANGLE | C -N -CX    50.0      121.90    AA general  (was C-N-CT)<br>*from parm10.dat*                                                                                                        | c -N -CX    50.0      121.90    AA general  (was C-N-CT)                                                                                                         |
| O -C -n -hn | DIHE  | H -N -C -O    1    2.50        180.0            -2.         JCC,7,(1986),230<br>H -N -C -O    1    2.00          0.0             1.         J.C.cistrans-NMA DE<br>*from parm10.dat* | O -C -n -hn   1    2.50        180.0            -2.         JCC,7,(1986),230<br>O -C -n -hn    1    2.00          0.0             1.         J.C.cistrans-NMA DE |
| O -C -n -c3 | DIHE  | O -C -N -CT   4   10.000       180.000           2.000<br>*from frcmod*                                                                                                              | O -C -n -c3  4   10.000       180.000           2.000                                                                                                            |
| CX-C -n -hn | DIHE  | CT-C -N -H    4   10.000       180.000           2.000<br>*from frcmod*                                                                                                              | CX-C -n -hn   4   10.000       180.000           2.000                                                                                                           |
| o -c -N -CX | DIHE  | O -C -N -CT   4   10.000       180.000           2.000<br>*from frcmod*                                                                                                              | o -c -N -CX  4   10.000       180.000           2.000                                                                                                            |
| c3-c -N -CX | DIHE  | CT-C -N -CT   4   10.000       180.000           2.000<br>*from frcmod*                                                                                                              | c3-c -N -CX   4   10.000       180.000           2.000                                                                                                           |
| CX-C-n-c3   | DIHE  | CT-C -N -CT   4   10.000       180.000           2.000 *from frcmod*                                                                                                                 | CX-C -n -c3   4   10.000       180.000           2.000                                                                                                           |

With `SCS_bb.frcmod`, the structure containing `SCS` can now be parameterised by running `tleap_parameterise.in`:
```
tleap -i tleap_parameterise.in > tleap_parameterise.out
```
This finally makes the `.prmtop` and `.rst` files from which the simulations can be initiated.


## Simulations

With the `.prmtop` and `.rst` files made above, simulations can be run from the `.sh` files found in these directories, which give instructions to submit the jobs with the workload manager `slurm`. Simulations were run with multiple steps of gradual heating and releasing of constraints prior to production run. Here we describe the conditions of each step with reference to the parameters used in AmberTools input format. Stage 1 begins the setup with an energy minimization (imin=1) of 1000 cycles to relax bad contacts in the initial structure. Stage 2 starts molecular dynamics under constant volume (NVT) conditions (ntb=1, ntp=0), using a Langevin thermostat (ntt=3) with strong coupling (gamma_ln=10.0) and a low temperature of 100 K, while keeping all heavy atoms severely restrained with wt_restraint = 25 kcal/mol·Å². Stage 3 continues NVT heating to 200 K, reducing the friction to γ = 5.0 and maintaining wt_restraint = 25, restarting from the previous stage. Stage 4 completes the heating phase to 300 K, still NVT and with wt_restraint = 25. In stage 5, the simulation transitions to constant pressure (NPT) (ntp=1, ntb=2), introducing a barostat with τp=0.1 ps, while lowering wt_restraint to 12. Stages 6 to 8 maintain NPT conditions at 300 K, with gradually decreasing wt_restraint values of 6, 3, and 1 respectively, and a small increase in the time step from 0.001 ps to 0.002 ps in stage 8 as the system becomes more stable. Stage 9 continues at 300 K and 1 bar with wt_restraint = 0.5 to allow near-unrestrained relaxation. Finally, the production run begins with fully unrestrained NPT dynamics (wt_restraint = 0.0), a gentler thermostat (γ=2.0), a longer barostat coupling (τp=2.5 ps), and a 2 fs timestep, marking the transition to true equilibrium sampling under physiological conditions.

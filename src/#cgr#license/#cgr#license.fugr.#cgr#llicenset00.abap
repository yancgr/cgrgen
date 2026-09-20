*---------------------------------------------------------------------*
*    view related data declarations
*---------------------------------------------------------------------*
*...processing: /CGR/LICENSE....................................*
DATA:  BEGIN OF STATUS_/CGR/LICENSE                  .   "state vector
         INCLUDE STRUCTURE VIMSTATUS.
DATA:  END OF STATUS_/CGR/LICENSE                  .
CONTROLS: TCTRL_/CGR/LICENSE
            TYPE TABLEVIEW USING SCREEN '0001'.
*.........table declarations:.................................*
TABLES: */CGR/LICENSE                  .
TABLES: /CGR/LICENSE                   .

* general table data declarations..............
  INCLUDE LSVIMTDT                                .

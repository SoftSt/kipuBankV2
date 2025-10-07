# 🏦 KipuBankV2

### Versión: 2.0  
**Autor:** Jorge Andrés Jácome  
**Licencia:** MIT  
**Compilador:** Solidity ^0.8.24  
**Red de despliegue:** Sepolia Testnet  

---

## 📖 Descripción General  

**KipuBankV2** es una bóveda bancaria descentralizada **multi-token**, diseñada para gestionar depósitos y retiros en **ETH y ERC-20**, con **control de acceso basado en roles**, **contabilidad interna multi-token**, y validación de valores en USD a través de **Chainlink Data Feeds**.  

Esta segunda versión mejora significativamente la versión original (`KipuBank.sol`) incorporando **buenas prácticas de arquitectura, seguridad y documentación profesional**, con miras a un contrato listo para producción.  

---

## 🎯 Objetivos del Proyecto  

- Implementar un **banco descentralizado seguro** con soporte multi-activo.  
- Integrar **oráculos Chainlink** para obtener precios en tiempo real en USD.  
- Aplicar **control de acceso basado en roles (RBAC)** mediante OpenZeppelin AccessControl.  
- Incluir **eventos, validaciones y errores personalizados** para auditoría y trazabilidad.  
- Optimizar **uso de gas y seguridad** con patrones `checks-effects-interactions`, `constant` y `immutable`.  
- Documentar y estructurar el código siguiendo los estándares de Solidity NatSpec.  

---

## 🧩 Características Principales  

| Categoría | Descripción |
|------------|-------------|
| **Control de Acceso** | Sistema de roles `DEFAULT_ADMIN_ROLE` y `BANK_MANAGER_ROLE` con OpenZeppelin `AccessControl`. |
| **Soporte Multi-Token** | Permite depósitos y retiros de ETH (`address(0)`) y cualquier token ERC20. |
| **Contabilidad Interna** | Usa `mapping(address => mapping(address => uint256)) balances` para registrar los saldos de cada usuario por token. |
| **Oráculo Chainlink** | `AggregatorV3Interface` para conversión ETH/USD y control de límites bancarios. |
| **Eventos y Auditoría** | Eventos `DepositMade` y `WithdrawalMade` para trazabilidad on-chain. |
| **Seguridad** | Patrones `checks-effects-interactions`, modificador `nonZeroAmount`, y llamadas seguras con `SafeERC20`. |
| **Gas Efficiency** | Uso de variables `constant` y `immutable` donde aplica. |

---

## ⚙️ Variables Principales  

| Variable | Tipo | Descripción |
|-----------|------|-------------|
| `BANK_MANAGER_ROLE` | `bytes32` | Rol administrativo que permite configurar parámetros. |
| `priceFeed` | `AggregatorV3Interface` | Fuente de datos Chainlink para precios ETH/USD. |
| `bankCapUSD` | `uint256` | Límite máximo de valor total depositado en USD. |
| `withdrawLimitUSD` | `uint256` | Límite máximo por retiro. |
| `totalDeposited` | `uint256` | Monto total depositado en la bóveda. |
| `depositCount` | `uint256` | Número total de depósitos. |
| `withdrawalCount` | `uint256` | Número total de retiros. |
| `balances` | `mapping(address => mapping(address => uint256))` | Contabilidad multi-token por usuario. |

---

## 🔒 Seguridad  

KipuBankV2 aplica prácticas de seguridad reconocidas:  

- Uso de **`nonReentrant` pattern** (implícito mediante orden de ejecución).  
- Validación estricta de montos (`nonZeroAmount`).  
- Evita ataques de reentrada mediante la secuencia **checks → effects → interactions**.  
- Uso de **SafeERC20** para transferencias de tokens ERC-20 seguras.  
- Variables `constant` y `immutable` para minimizar consumo de gas y riesgos de modificación.  

---

## 📡 Oráculo Chainlink  

El contrato integra el oráculo **ETH/USD** de Chainlink (Sepolia):

```solidity
AggregatorV3Interface public priceFeed = AggregatorV3Interface(
    0x694AA1769357215DE4FAC081BF1F309ADC325306
);
```

Esto permite consultar el precio más reciente de ETH en USD y usarlo para controlar el **bankCap** y los límites de retiro.

---

## 🏗️ Instrucciones de Despliegue  

### 🧱 Despliegue en **Remix IDE**
1. Abre [Remix IDE](https://remix.ethereum.org).  
2. Crea un archivo `KipuBankV2.sol` y pega el código.  
3. Compila con:
   - Version: `0.8.24`
   - Optimization: `No (200 runs)`
4. Despliega con:
   ```solidity
   _priceFeed: 0x694AA1769357215DE4FAC081bf1f309aDC325306
   _bankCapUSD: 500000000
   _withdrawLimitUSD: 500000000
   ```
5. Selecciona la red **Sepolia Testnet** con MetaMask y haz click en **Deploy**.

---

## 🔍 Interacción Básica  

| Función | Descripción |
|----------|-------------|
| `deposit()` | Permite depositar ETH. |
| `withdraw(uint256 amount)` | Permite retirar ETH disponible. |
| `getVaultBalance(address user)` | Devuelve el balance ETH del usuario. |
| `getLatestPrice()` | Obtiene el último precio de ETH/USD desde Chainlink. |

---

## ⚙️ Roles y Permisos  

- `DEFAULT_ADMIN_ROLE`: otorgado al deployer, permite asignar roles.  
- `BANK_MANAGER_ROLE`: puede modificar límites (`bankCapUSD`, `withdrawLimitUSD`) y realizar mantenimiento administrativo.  

---

## 🧠 Decisiones de Diseño  

1. Se utilizó **OpenZeppelin AccessControl** por ser un estándar probado y seguro.  
2. Se empleó `AggregatorV3Interface` de Chainlink para tener oráculos confiables y auditados.  
3. El patrón de diseño sigue **checks-effects-interactions** para prevenir reentradas.  
4. Se definieron **eventos explícitos** para mejorar la trazabilidad y auditoría en Etherscan.  
5. La contabilidad se maneja por `mapping(address => mapping(address => uint256))`, permitiendo multi-token con un esquema claro y extensible.  

---

## 📈 Mejoras Futuras  

- Integración con ERC4626 (Vault Standard).  
- Implementar límites dinámicos según la volatilidad del mercado.  
- Incorporar funciones de staking y recompensas.  
- Soporte para múltiples oráculos y fallback feeds.  

---

## 🧾 Licencia  

Este proyecto está licenciado bajo la **MIT License**.  
© 2025 — KipuBankV2 by Jorge Andrés Jácome.  

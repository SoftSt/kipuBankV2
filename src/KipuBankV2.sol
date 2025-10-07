
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

/// @title KipuBankV2 - Bóveda bancaria descentralizada multi-token con límites y control de acceso.
/// @author Jorge Andrés Jácome
/// @notice Permite a los usuarios depositar y retirar de ETH y ERC20 con validación en USD usando Chainlink.
contract KipuBankV2 is AccessControl {
    using SafeERC20 for IERC20;

    // ============================
    // ======== EVENTS ============
    // ============================

    /// @notice Se emite cuando un usuario realiza un depósito de ETH.
    /// @param user Dirección del usuario que depositó.
    /// @param amount Monto depositado en wei.
    event DepositMade(address indexed user, uint256 amount);

    /// @notice Se emite cuando un usuario retira ETH.
    /// @param user Dirección del usuario que retiró.
    /// @param amount Monto retirado en wei.
    event WithdrawalMade(address indexed user, uint256 amount);

    /// @notice Se emite cuando un usuario deposita un token ERC-20.
    /// @param user Dirección del usuario.
    /// @param token Dirección del token depositado.
    /// @param amount Monto depositado.
    event TokenDeposit(address indexed user, address indexed token, uint256 amount);

    /// @notice Se emite cuando un usuario retira un token ERC-20.
    /// @param user Dirección del usuario.
    /// @param token Dirección del token retirado.
    /// @param amount Monto retirado.
    event TokenWithdraw(address indexed user, address indexed token, uint256 amount);

    // ============================
    // ======== ERRORS ============
    // ============================

    error MaxBankCapReached();
    error WithdrawLimitExceeded();
    error InsufficientBalance();
    error ZeroAmountNotAllowed();
    error OracleNotAvailable();

    // ============================
    // ======== ROLES =============
    // ============================

    bytes32 public constant BANK_MANAGER_ROLE = keccak256("BANK_MANAGER_ROLE");

    // ============================
    // ======== STATE =============
    // ============================

    /// @notice Límite global del banco en USD (6 decimales).
    uint256 public immutable bankCapUSD;

    /// @notice Límite máximo por retiro en USD (6 decimales).
    uint256 public immutable withdrawLimitUSD;

    /// @notice Oráculo Chainlink ETH/USD.
    AggregatorV3Interface public priceFeed;

    /// @notice Contabilidad multi-token (token => usuario => saldo).
    mapping(address => mapping(address => uint256)) private balances;

    /// @notice Monto total depositado en ETH.
    uint256 public totalDeposited;

    /// @notice Número de depósitos realizados.
    uint256 public depositCount;

    /// @notice Número de retiros realizados.
    uint256 public withdrawalCount;

    // ============================
    // ======== MODIFIERS =========
    // ============================

    /// @notice Requiere que el monto no sea cero.
    /// @param amount Monto a validar.
    modifier nonZeroAmount(uint256 amount) {
        if (amount == 0) revert ZeroAmountNotAllowed();
        _;
    }

    // ============================
    // ======== CONSTRUCTOR =======
    // ============================

    /// @notice Inicializa el contrato con el oráculo y límites.
    /// @param _priceFeed Dirección del oráculo Chainlink ETH/USD.
    /// @param _bankCapUSD Límite total en USD (6 decimales).
    /// @param _withdrawLimitUSD Límite por retiro en USD (6 decimales).
    constructor(address _priceFeed, uint256 _bankCapUSD, uint256 _withdrawLimitUSD) {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(BANK_MANAGER_ROLE, msg.sender);

        priceFeed = AggregatorV3Interface(_priceFeed);
        bankCapUSD = _bankCapUSD;
        withdrawLimitUSD = _withdrawLimitUSD;
    }

    // ============================
    // ======== DEPOSIT ===========
    // ============================

    /// @notice Permite a un usuario depositar ETH.
    function deposit() public payable nonZeroAmount(msg.value) {
        uint256 usdValue = ethToUSD(msg.value);
        if (getTotalBankUSD() + usdValue > bankCapUSD) revert MaxBankCapReached();

        balances[address(0)][msg.sender] += msg.value;
        totalDeposited += msg.value;
        depositCount++;

        emit DepositMade(msg.sender, msg.value);
    }

    /// @notice Permite depositar tokens ERC-20.
    /// @param token Dirección del token a depositar.
    /// @param amount Monto a depositar.
    function depositToken(address token, uint256 amount) external nonZeroAmount(amount) {
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        balances[token][msg.sender] += amount;

        emit TokenDeposit(msg.sender, token, amount);
    }

    // ============================
    // ========= WITHDRAW =========
    // ============================

    /// @notice Permite al usuario retirar ETH.
    /// @param amount Monto en wei a retirar.
    function withdraw(uint256 amount) external nonZeroAmount(amount) {
        if (balances[address(0)][msg.sender] < amount) revert InsufficientBalance();

        uint256 usdValue = ethToUSD(amount);
        if (usdValue > withdrawLimitUSD) revert WithdrawLimitExceeded();

        balances[address(0)][msg.sender] -= amount;
        withdrawalCount++;
        _safeTransfer(msg.sender, amount);

        emit WithdrawalMade(msg.sender, amount);
    }

    /// @notice Permite al usuario retirar tokens ERC-20.
    /// @param token Dirección del token.
    /// @param amount Monto a retirar.
    function withdrawToken(address token, uint256 amount) external nonZeroAmount(amount) {
        if (balances[token][msg.sender] < amount) revert InsufficientBalance();

        balances[token][msg.sender] -= amount;
        IERC20(token).safeTransfer(msg.sender, amount);

        emit TokenWithdraw(msg.sender, token, amount);
    }

    // ============================
    // ======== PRIVATE FX ========
    // ============================

    /// @dev Transferencia segura de ETH.
    /// @param to Dirección del receptor.
    /// @param amount Monto a transferir.
    function _safeTransfer(address to, uint256 amount) private {
        (bool success, ) = to.call{value: amount}("");
        require(success, "Transfer failed");
    }

    // ============================
    // ========= VIEW FX ==========
    // ============================

    /// @notice Convierte un monto de ETH a USD usando Chainlink.
    /// @param amountInWei Monto en wei.
    /// @return Valor en USD (6 decimales).
    function ethToUSD(uint256 amountInWei) public view returns (uint256) {
        (, int256 price,,,) = priceFeed.latestRoundData();
        if (price <= 0) revert OracleNotAvailable();

        return (amountInWei * uint256(price)) / 1e20;
    }

    /// @notice Devuelve el saldo del usuario en ETH.
    /// @param user Dirección del usuario.
    /// @return Saldo en wei.
    function getVaultBalance(address user) external view returns (uint256) {
        return balances[address(0)][user];
    }

    /// @notice Devuelve el saldo del usuario para un token ERC-20.
    /// @param token Dirección del token.
    /// @param user Dirección del usuario.
    /// @return Saldo del token.
    function getTokenBalance(address token, address user) external view returns (uint256) {
        return balances[token][user];
    }

    /// @notice Devuelve el total de ETH depositado convertido a USD.
    /// @return Total en USD.
    function getTotalBankUSD() public view returns (uint256) {
        uint256 ethBalance = address(this).balance;
        return ethToUSD(ethBalance);
    }

    // ============================
    // ===== ADMIN FUNCTIONS ======
    // ============================

    /// @notice Permite al rol BANK_MANAGER actualizar el oráculo.
    /// @param _feed Nueva dirección del oráculo.
    function setPriceFeed(address _feed) external onlyRole(BANK_MANAGER_ROLE) {
        priceFeed = AggregatorV3Interface(_feed);
    }

    /// @notice Permite recibir ETH directamente.
    receive() external payable {
        deposit();
    }
}
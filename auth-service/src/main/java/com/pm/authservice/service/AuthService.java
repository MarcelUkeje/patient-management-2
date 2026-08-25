package com.pm.authservice.service;

import com.pm.authservice.dto.LoginRequestDTO;
import com.pm.authservice.model.User;
import com.pm.authservice.util.JwtUtil;
import io.jsonwebtoken.Jwt;
import io.jsonwebtoken.JwtException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.util.Optional;

@Service
public class AuthService {
    private final UserService userService;
    private final PasswordEncoder passwordEncoder;
    private final JwtUtil jwtUtil;

    public AuthService(UserService userService, PasswordEncoder passwordEncoder, JwtUtil jwtUtil) {
        this.userService = userService;
        this.passwordEncoder = passwordEncoder;
        this.jwtUtil = jwtUtil;
    }

    public Optional<String> authenticate(LoginRequestDTO loginRequestDTO) {
        Optional<User> userOpt = userService.findByEmail(loginRequestDTO.getEmail());
        System.out.println("User found: " + userOpt.isPresent());
        if (userOpt.isPresent()) {
            boolean matches = passwordEncoder.matches(loginRequestDTO.getPassword(), userOpt.get().getPassword());
            System.out.println("Password matches: " + matches);
            if (matches) {
                return Optional.of(jwtUtil.generateToken(userOpt.get().getEmail(), userOpt.get().getRole()));
            }
        }
        return Optional.empty();
    }

    public boolean validateToken(String token) {
        try{
            jwtUtil.validateToken(token);
            return true;
        } catch (JwtException e) {
            return false;
        }
    }
}

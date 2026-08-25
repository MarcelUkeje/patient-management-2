package com.pm.appointmentservice.controller;

import com.pm.appointmentservice.dto.AppointmentResponseDto;
import com.pm.appointmentservice.service.AppointmentService;
import java.time.LocalDateTime;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/appointments")
public class AppointmentController {

  private final AppointmentService appointmentService;

  public AppointmentController(AppointmentService appointmentService) {
    this.appointmentService = appointmentService;
  }

  @GetMapping
  public List<AppointmentResponseDto> getAppointmentsByDateRange(
      @RequestParam LocalDateTime from,
      @RequestParam LocalDateTime to
  ){
    return appointmentService.getAppointmentsByDateRange(from, to);
  }

  @org.springframework.web.bind.annotation.PostMapping
  public AppointmentResponseDto createAppointment(@jakarta.validation.Valid @org.springframework.web.bind.annotation.RequestBody com.pm.appointmentservice.dto.AppointmentRequestDto request) {
    return appointmentService.createAppointment(request);
  }
}

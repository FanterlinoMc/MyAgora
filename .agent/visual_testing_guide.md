# Visual Testing Guide - Customer Onboarding

## Purpose
This guide helps you visually verify that all onboarding screens are displaying correctly with the new improvements.

## Test Scenarios

### Scenario 1: New Customer Onboarding

#### Step 1: Sign In Page
**Expected:**
- Clean sign-in interface
- Google/Email sign-in options
- Loading states work properly

**Test:**
1. Open the app
2. Verify sign-in page loads
3. Sign in with test account

---

#### Step 2: Role Selection (Step 1 of 2)
**Expected:**
- Dark background (#020817)
- "Step 1 of 2" indicator at top
- Progress bar showing 50% completion
- Two role cards: "Become a Shopper" and "Ignite Your Business"
- Cards have smooth hover effects
- Feature lists are visible
- "Continue" button appears when a role is selected
- Button text changes based on selection

**Visual Checklist:**
- [ ] Background is dark navy blue
- [ ] Step indicator shows "Step 1 of 2"
- [ ] Progress bar is visible and at 50%
- [ ] Both role cards are clearly visible
- [ ] Text is white and readable
- [ ] Icons are visible
- [ ] Feature lists are formatted correctly
- [ ] Continue button appears after selection
- [ ] Button is white with dark text

**Test:**
1. Select "Become a Shopper"
2. Verify button text says "Continue to Customer Profile"
3. Click Continue

---

#### Step 3: Customer Profile Setup (Step 2 of 2)
**Expected:**
- Dark background (#020817)
- "Step 2 of 2" indicator at top
- Progress bar showing 100% completion
- Title: "Complete Your Profile"
- Subtitle: "Tell us a bit about yourself to get started."
- Profile photo picker with gradient border
- Form fields for:
  - Full Name (required)
  - Phone Number (optional)
- All text is white and readable
- Form fields have glassmorphic background
- Submit button is white with dark text: "Complete Setup"
- "Not a customer? Create a Store instead" link at bottom

**Visual Checklist:**
- [ ] Background is dark navy blue
- [ ] Step indicator shows "Step 2 of 2"
- [ ] Progress bar is at 100%
- [ ] Header text is white and bold
- [ ] Subtitle is white with opacity
- [ ] Profile photo circle has gradient border
- [ ] Camera icon is visible on photo picker
- [ ] Form field labels are white
- [ ] Form field inputs are white
- [ ] Placeholder text is visible (white with opacity)
- [ ] Field icons are visible
- [ ] Submit button is white with dark text
- [ ] Role switch link is visible

**Test:**
1. Click on profile photo circle
2. Select an image
3. Verify image displays in circle
4. Enter name: "Test User"
5. Enter phone: "+1 234 567 8900"
6. Click "Complete Setup"
7. Verify loading state shows progress
8. Verify navigation to main app

---

### Scenario 2: New Business Owner Onboarding

#### Step 1: Sign In Page
(Same as Scenario 1)

---

#### Step 2: Role Selection (Step 1 of 2)
**Test:**
1. Select "Ignite Your Business"
2. Verify button text says "Continue to Business Setup"
3. Click Continue

---

#### Step 3: Business Setup (Step 2 of 2)
**Expected:**
- Dark background (#020817)
- "Step 2 of 2" indicator at top
- Progress bar showing 100% completion
- Title: "Digital Identity" (or localized equivalent)
- Subtitle: "Setup your storefront in minutes"
- Form fields for:
  - Business Name (required)
  - Phone Number (required)
  - Address (required)
  - City (required)
  - Business Hours (optional)
  - Website (optional)
  - Business Photo/Video
- All text is white and readable
- Submit button is white with dark text
- "Not a business? Shop instead" link at bottom

**Visual Checklist:**
- [ ] Background is dark navy blue
- [ ] Step indicator shows "Step 2 of 2"
- [ ] Progress bar is at 100%
- [ ] Header text is white and bold
- [ ] Subtitle is white with opacity
- [ ] All form fields are visible
- [ ] Form field labels are white
- [ ] Form field inputs are white
- [ ] Media uploader is visible
- [ ] Submit button is white with dark text
- [ ] Role switch link is visible

**Test:**
1. Fill in all required fields
2. Upload business photo
3. Click submit
4. Verify loading state
5. Verify navigation to Product Type selection

---

## Error State Testing

### Test 1: Validation Errors
**Steps:**
1. Go to profile setup
2. Leave name field empty
3. Click submit
4. **Expected:** Red error message under field
5. **Visual Check:** Error text is red and readable

### Test 2: Network Errors
**Steps:**
1. Disconnect internet
2. Try to submit form
3. **Expected:** Error dialog appears
4. **Visual Check:** Error message is clear and has retry button

### Test 3: Loading Timeout
**Steps:**
1. Wait on loading screen for 10+ seconds
2. **Expected:** Timeout message appears
3. **Visual Check:** Message suggests checking internet connection

---

## Responsive Design Testing

### Desktop (>1200px)
- [ ] Forms are centered with max-width constraint
- [ ] Text is readable
- [ ] Buttons are appropriately sized
- [ ] Images scale properly

### Tablet (600-1200px)
- [ ] Layout adjusts appropriately
- [ ] Touch targets are large enough
- [ ] Text remains readable

### Mobile (<600px)
- [ ] Single column layout
- [ ] Keyboard doesn't cover form fields
- [ ] Buttons are full width
- [ ] Text is still readable

---

## Accessibility Testing

### Keyboard Navigation
- [ ] Can tab through all form fields
- [ ] Can submit form with Enter key
- [ ] Focus indicators are visible

### Screen Reader
- [ ] Form labels are announced
- [ ] Error messages are announced
- [ ] Button purposes are clear

---

## Performance Testing

### Loading Times
- [ ] Initial page load < 2 seconds
- [ ] Form submission < 3 seconds
- [ ] Image upload shows progress
- [ ] No janky animations

### Memory Usage
- [ ] No memory leaks when navigating
- [ ] Images are properly disposed
- [ ] Controllers are disposed

---

## Cross-Browser Testing

### Chrome
- [ ] All features work
- [ ] Styling is correct
- [ ] Animations are smooth

### Firefox
- [ ] All features work
- [ ] Styling is correct
- [ ] Animations are smooth

### Safari
- [ ] All features work
- [ ] Styling is correct
- [ ] Animations are smooth

### Edge
- [ ] All features work
- [ ] Styling is correct
- [ ] Animations are smooth

---

## Sign-Off Checklist

Before marking onboarding as production-ready:

- [ ] All visual elements display correctly
- [ ] All text is readable on dark background
- [ ] All animations are smooth
- [ ] All form validations work
- [ ] All error states are handled
- [ ] All loading states provide feedback
- [ ] Navigation flow is logical
- [ ] Responsive design works on all screen sizes
- [ ] Keyboard navigation works
- [ ] No console errors
- [ ] No performance issues
- [ ] Works across all major browsers

---

## Known Issues

Document any issues found during testing:

1. **Issue:** [Description]
   - **Severity:** High/Medium/Low
   - **Steps to Reproduce:** [Steps]
   - **Expected:** [What should happen]
   - **Actual:** [What actually happens]
   - **Status:** Open/In Progress/Fixed

---

## Notes

- Test with real user accounts, not just test data
- Test with slow network connections
- Test with different image sizes and formats
- Test with very long text inputs
- Test with special characters in inputs

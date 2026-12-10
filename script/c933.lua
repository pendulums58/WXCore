-- SPDi43-10 コードアクセル　Ｍドラゴン
-- 【常】：このシグニは【ソウル】が付いているかぎり、【シャドウ（コストの合計が１以下のアーツ）】を得る。
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《マキナ・スリーNEO》がいる場合、以下の２つから１つを選ぶ。①対戦相手のデッキの上からカードを６枚トラッシュに置く。②《黒》を支払ってもよい。そうした場合、このターン、次にあなたのルリグがアタックしたとき、そのアタックの間、対戦相手のライフクロスが０枚であるかぎり、対戦相手は【ガード】ができない。
local s,id=GetID()
local MACHINA=928
function s.initial_effect(c)
  -- [の間] 【常】 인쇄된 코스트의 합계(사용 코스트 증감은 보지 않는다, FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return e:GetHandler():GetSoul()~=nil end)
  e1:SetValue(function(e,src) return src~=nil and src:IsType(TYPE_ARTS) and src:GetCostTotal()<=1 end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(MACHINA) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,6),REASON_EFFECT)
      return
    end
    if not (Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}")) then return end
    -- [の間] 「このターン、次に」 루리그가 어택했을 때 그 어택 동안
    local done=false
    local t=Effect.CreateEffect(e:GetHandler())
    t:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    t:SetDescription(aux.Stringid(id,1))
    t:SetCode(EVENT_ATTACK)
    t:SetCondition(function(e2,tp2,eg)
      local a=eg:GetFirst()
      return not done and a and a:GetControler()==tp2 and (a:IsType(TYPE_LRIG) or a:IsType(TYPE_ASSIST_LRIG))
    end)
    t:SetOperation(function(e2,tp2)
      done=true
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_FIELD)
      g:SetCode(EFFECT_CANNOT_GUARD)
      g:SetTargetRange(0,1)
      g:SetCondition(function() return Duel.GetMatchingGroup(nil,1-tp2,LOCATION_LIFE,0,nil):GetCount()==0 end)
      g:SetReset(RESET_ATTACK)
      Duel.RegisterEffect(g,tp2)
    end)
    t:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(t,tp)
  end)
  c:RegisterEffect(e2)
end
